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
          pkgs.git
          pkgs.jq
          pkgs.systemd
        ];
        text = ''
          repo="github:Cody-W-Tucker/nix-config"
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

          build() {
            local root=$1 ref=$2 host=$3
            echo "Building $host from $ref"
            nix build --keep-going --out-link "$roots/$root" \
              "$ref#nixosConfigurations.$host.config.system.build.toplevel"
          }

          # Fridays: update the inputs, then ship and merge them before main is built.
          if [ "$(date +%u)" = 5 ]; then
            systemd-run --user --machine=${config.codyos.site.user.name}@.host \
              --unit=nightly-inputs --collect --wait \
              --property=EnvironmentFile=${config.sops.templates."opencode-env".path} \
              --property=RuntimeMaxSec=8h --property=TimeoutStopSec=5min --property=UMask=0077 \
              ${pkgs.python3}/bin/python ${./_nightly-inputs.py} \
              ${./_nightly-escalate.py} https://opencode.${config.codyos.site.domain} || status=1
          fi

          main=$(locked_ref "$repo")
          build beast "$main" beast || status=1
          build nas "$main" nas || status=1

          exit "$status"
        '';
      };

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
