{
  den.aspects.nightly-build.meta.need =
    "Updates are already built when I run update, and the NAS follows main by itself.";
  den.aspects.nightly-build.nixos =
    {
      config,
      pkgs,
      ...
    }:

    let
      nightlyBuild = pkgs.writeShellApplication {
        name = "nightly-build";
        runtimeInputs = [
          config.nix.package
          pkgs.curl
          pkgs.git
          pkgs.jq
          pkgs.systemd
        ];
        text = ''
          repo="github:Cody-W-Tucker/nix-config"
          pulls_url="https://api.github.com/repos/Cody-W-Tucker/nix-config/pulls?state=open&head=Cody-W-Tucker:update/flake-lock"
          roots=/nix/var/nix/gcroots/nightly-build
          mkdir -p "$roots"
          status=0

          # Pin one revision per run so every host builds the same commit.
          # Explicit returns: errexit is off when this runs inside an `if`.
          locked_ref() {
            local meta rev
            meta=$(nix flake metadata --refresh --json "$1") || return 1
            rev=$(jq -er '.locked.rev' <<<"$meta") || return 1
            echo "$repo?rev=$rev"
          }

          open_pr_ref() {
            local json rev
            json=$(curl -fsSL "$pulls_url") || return 1
            rev=$(jq -er 'if length == 0 then "none" else
              .[0] | select(.user.login == "github-actions[bot]" and
              .head.repo.full_name == "Cody-W-Tucker/nix-config" and
              .base.ref == "main" and .draft == false) |
              .head.sha | select(test("^[0-9a-f]{40}$")) end' <<<"$json") || return 1
            echo "$rev"
          }

          build() {
            local root=$1 ref=$2 host=$3
            echo "Building $host from $ref"
            nix build --keep-going --out-link "$roots/$root" \
              "$ref#nixosConfigurations.$host.config.system.build.toplevel"
          }

          # Pending flake-update PR (opened weekly by CI); validate and merge via nightly-inputs first.
          if ! sha=$(open_pr_ref); then
            echo "Cannot verify update PR; retaining cached builds" >&2
            status=1
          elif [ "$sha" != none ]; then
            systemd-run --user --machine=${config.codyos.site.user.name}@.host \
              --unit=nightly-inputs --collect --wait \
              --property=EnvironmentFile=${config.sops.templates."opencode-env".path} \
              --property=RuntimeMaxSec=6h --property=UMask=0077 \
              ${pkgs.python3}/bin/python ${./_nightly-inputs.py} "$sha" \
              ${./_nightly-escalate.py} https://opencode.${config.codyos.site.domain} || status=1
          else
            rm -f "$roots"/pr-*
          fi

          main=$(locked_ref "$repo")
          build beast "$main" beast || status=1
          build nas "$main" nas || status=1

          exit "$status"
        '';
      };

      # The NAS checkout may hold work that is deployed but not pushed. Only
      # switch when it is clean and fully pushed; otherwise leave the running
      # system alone. Read-only: never touches the checkout.
      checkoutIsPushed = pkgs.writeShellApplication {
        name = "nixos-upgrade-checkout-is-pushed";
        runtimeInputs = [
          pkgs.git
          pkgs.util-linux
        ];
        text = ''
          checkout=/etc/nixos
          as_owner() { runuser -u ${config.codyos.site.user.name} -- git -C "$checkout" "$@"; }
          changes=$(as_owner status --porcelain) || exit 1
          if [ -n "$changes" ]; then
            echo "Skipping NAS switch: $checkout has uncommitted changes:"
            echo "$changes"
            exit 1
          fi
          ahead=$(as_owner rev-list --count '@{upstream}..HEAD') || exit 1
          if [ "$ahead" -ne 0 ]; then
            echo "Skipping NAS switch: $checkout has $ahead unpushed commit(s)."
            exit 1
          fi
        '';
      };
    in
    {
      system.autoUpgrade = {
        enable = true;
        flake = "github:Cody-W-Tucker/nix-config#nas";
        upgrade = false;
        dates = "04:00";
      };

      nix = {
        daemonCPUSchedPolicy = "batch";
        daemonIOSchedClass = "idle";
      };

      # Waits for a running nightly build, so the switch uses what it built.
      systemd = {
        services = {
          nixos-upgrade = {
            after = [ "nightly-build.service" ];
            serviceConfig.ExecCondition = "${checkoutIsPushed}/bin/nixos-upgrade-checkout-is-pushed";
          };

          nightly-build = {
            description = "Build all hosts from main for the binary cache";
            after = [ "network-online.target" ];
            wants = [ "network-online.target" ];
            restartIfChanged = false;
            unitConfig.X-StopOnRemoval = false;
            environment.HOME = "/root";
            serviceConfig = {
              Type = "oneshot";
              ExecStart = "${nightlyBuild}/bin/nightly-build";
              StateDirectory = "runtime-truth";
              ExecStopPost = "-${pkgs.python3}/bin/python3 ${../observability/runtime-truth.py} mark %n";
              Nice = 19;
              IOSchedulingClass = "idle";
              CPUSchedulingPolicy = "batch";
            };
          };
        };

        timers.nightly-build = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnCalendar = "*-*-* 03:00";
            RandomizedDelaySec = "15min";
            Persistent = true;
          };
        };
      };
    };
}
