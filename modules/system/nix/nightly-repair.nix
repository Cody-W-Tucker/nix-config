{ den, ... }:
{
  den.aspects.nightly-repair = {
    meta.need = {
      experience = "An agent fixes overnight build conflicts and the NAS retries the repaired update without waiting for another night.";
      partOf = "nightly-build";
    };
    includes = [ den.aspects.escalate ];

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        inherit (config.codyos.site) user;
        request = "/run/nightly-repair-revision";
        upstream = "github:Cody-W-Tucker/nix-config";
        packageConflict = config.services.kintsugi.protocols.package-conflict;
        protocolCommand =
          name: runtimeInputs: text:
          lib.getExe (
            pkgs.writeShellApplication {
              name = "package-conflict-${name}";
              inherit runtimeInputs text;
            }
          );
        updateFailed =
          inputs:
          "The overnight flake update failed. Updates to ${inputs} were not merged, so both hosts stay on the versions they had.";
        nightlyRepair = pkgs.writeShellApplication {
          name = "nightly-repair";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.systemd
            config.services.kintsugi.package
          ];
          excludeShellChecks = [
            "SC2089"
            "SC2090"
          ];
          runtimeEnv = {
            BUILD_INSTRUCTIONS = lib.optionalString (
              packageConflict.approved == packageConflict.version
            ) "Fix the build through Kata and verify both hosts in the pipeline.";
            RETRY_INSTRUCTIONS = lib.trim ''
              For a package conflict, fix the build through Kata and verify both hosts in the pipeline.
              Only after the repair merges, confirm its full merge SHA is the current upstream main.
              Request the immediate native retry with: echo FULL_MERGE_SHA > ${request}
              Check nightly-build and nixos-upgrade logs for the result. Never activate directly.
              Leave unrelated service degradation to service monitoring.
            '';
            OWN_UPDATE_FAILED = updateFailed "your own projects";
            UPSTREAM_UPDATE_FAILED = updateFailed "upstream packages";
            UPDATE_INSTRUCTIONS = lib.trim ''
              Start with: journalctl -u nightly-inputs@UPDATE_SCOPE --since -12h
              The next update waits until no update/flake-inputs-UPDATE_SCOPE-* branch is left.
            '';
          };
          text = builtins.readFile ./nightly-repair.sh;
        };
      in
      {
        codyos.escalate.handledUnits = [
          "nightly-inputs@.*"
          "nightly-build[.]service"
          "nixos-upgrade[.]service"
        ];

        services.kintsugi.protocols.package-conflict = {
          approved = "089d8e9289af";
          diagnose = protocolCommand "diagnose" [ ] ''
            message=$(cat)
            exec pi -p --no-session --no-tools --no-mcp --no-extensions --no-skills \
              --no-prompt-templates --no-context-files -- "$message" </dev/null
          '';
          evidence = protocolCommand "evidence" [ pkgs.systemd ] ''
            systemctl list-units --failed --plain --no-legend --no-pager
            journalctl --dmesg --priority err --since -12h --lines 40 --no-pager
            journalctl --unit nightly-build --unit nixos-upgrade --unit nightly-retry --since -12h --lines 400 --no-pager
          '';
          status =
            protocolCommand "status"
              [
                pkgs.gnugrep
                pkgs.systemd
              ]
              ''
                states=$(systemctl show --property ActiveState --value nightly-retry nightly-build nixos-upgrade)
                if grep -qx activating <<<"$states"; then
                  echo running
                elif systemctl is-failed --quiet nightly-build nixos-upgrade; then
                  echo failed
                else
                  echo healthy
                fi
              '';
          head =
            protocolCommand "head"
              [
                config.nix.package
                pkgs.jq
              ]
              ''
                nix flake metadata --json --refresh ${upstream} | jq -er .locked.rev
              '';
          contains = protocolCommand "contains" [ pkgs.git ] ''
            git -C /etc/nixos fetch --quiet origin main
            if git -C /etc/nixos merge-base --is-ancestor "$1" "$2"; then
              echo yes
            else
              [ $? = 1 ] && echo no
            fi
          '';
          retry = protocolCommand "retry" [ ] ''
            echo "$1" >${request}
          '';
        };

        systemd = {
          tmpfiles.rules = [ "f ${request} 0600 ${user.name} users - -" ];
          paths.nightly-retry = {
            wantedBy = [ "multi-user.target" ];
            pathConfig.PathChanged = request;
          };
          services = {
            nightly-retry = {
              description = "Retry a repaired overnight build from upstream main";
              path = [
                config.nix.package
                pkgs.jq
                pkgs.systemd
              ];
              serviceConfig.Type = "oneshot";
              serviceConfig.TimeoutStartSec = "3h";
              script = ''
                systemctl is-failed --quiet nightly-build.service nixos-upgrade.service nightly-inputs@own.service nightly-inputs@upstream.service || exit 0
                revision=$(head -c 42 ${request})
                [[ "$revision" =~ ^[0-9a-f]{40}$ ]]
                main=$(nix flake metadata --json --refresh ${upstream} | jq -er '.locked.rev')
                [ "$revision" = "$main" ]
                [ "$revision" != "$(cat /run/nightly-retry-last 2>/dev/null || true)" ] || exit 0
                echo "$revision" > /run/nightly-retry-last
                systemctl start nightly-build.service
                systemctl start --no-block nixos-upgrade.service
              '';
            };
            "nightly-repair@" = {
              description = "Open a repair session for a failed nightly update (%i)";
              restartIfChanged = false;
              unitConfig.X-StopOnRemoval = false;
              path = [
                "/etc/profiles/per-user/${user.name}"
                "/run/current-system/sw"
              ];
              serviceConfig = {
                Type = "oneshot";
                User = user.name;
                ExecStart = "${nightlyRepair}/bin/nightly-repair %i";
                TimeoutStartSec = "15min";
              };
            };
          };
        };
      };
  };
}
