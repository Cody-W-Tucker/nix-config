{ den, ... }:
let
  health = "nixos-upgrade-health";
in
{
  den.aspects.upgrade-health = {
    meta.need = "If the NAS switches itself overnight and something breaks, it goes back to the last good version.";
    includes = [ den.aspects.nightly-repair ];
    nixos =
      { config, pkgs, ... }:
      let
        runtimeInputs = [
          pkgs.coreutils
          config.nix.package
          config.systemd.package
        ];
        common = ''
          state=/run/${health}
          rejected=/var/lib/${health}/rejected
          profile=/nix/var/nix/profiles/system

          # Units a timer starts fail on their own schedule, so they say nothing about the switch.
          unhealthy() {
            local scope unit
            for scope in "" "--user --machine=${config.codyos.site.user.name}@.host"; do
              # shellcheck disable=SC2086
              systemctl $scope list-units --state=failed,auto-restart --plain --no-legend |
                while read -r unit _; do
                  [ "$unit" != nixos-upgrade.service ] || continue
                  case "$(systemctl $scope show --property=TriggeredBy --value "$unit" || true)" in
                    *.timer*) ;;
                    *) echo "''${scope:+user/}$unit" ;;
                  esac
                done || true
            done | sort -u || true
          }
        '';
        notRejected = pkgs.writeShellApplication {
          name = "${health}-not-rejected";
          inherit runtimeInputs;
          text = ''
            built=$(readlink -f /nix/var/nix/gcroots/nightly-build/nas || true)
            if [ -n "$built" ] && [ "$built" = "$(cat /var/lib/${health}/rejected 2>/dev/null)" ]; then
              echo "Skipping NAS switch: main still builds $built, which was rolled back."
              exit 1
            fi
          '';
        };
        snapshot = pkgs.writeShellApplication {
          name = "${health}-snapshot";
          inherit runtimeInputs;
          text = common + ''
            mkdir -p "$state" "$(dirname "$rejected")"
            readlink "$profile" > "$state/generation" || rm -f "$state/generation"
            unhealthy > "$state/units-first" || true
            sleep 1m
            unhealthy > "$state/units-second" || true
            # Keep units seen in either sample, so one that fails on and off is not mistaken for new breakage.
            sort -u "$state/units-first" "$state/units-second" > "$state/units"
          '';
        };
        repairScript =
          let
            execStart = config.systemd.services."nightly-repair@".serviceConfig.ExecStart;
          in
          builtins.head (
            builtins.split " " (if builtins.isList execStart then builtins.head execStart else execStart)
          );
        check = pkgs.writeShellApplication {
          name = health;
          inherit runtimeInputs;
          text = common + ''
            if [ ! -e "$state/generation" ]; then
              echo "No upgrade ran"
              exit 0
            fi
            previous=$(cat "$state/generation")
            rm -f "$state/generation" "$state/summary"
            current=$(readlink "$profile")

            report() {
              echo "$1" | tee "$state/summary"
              systemd-run --collect --wait --quiet --service-type=exec \
                --unit=${health}-repair \
                --property=User=${config.codyos.site.user.name} \
                --property=TimeoutStartSec=5min \
                --setenv=PATH=/etc/profiles/per-user/${config.codyos.site.user.name}/bin:/run/current-system/sw \
                ${repairScript} switch && exit 0
              exit 1
            }

            sleep 2m
            unhealthy > "$state/first"
            sleep 1m
            unhealthy > "$state/second"
            broken=$(comm -12 "$state/first" "$state/second" | comm -23 - "$state/units" | paste -sd ' ')

            if [ "$(readlink "$profile")" != "$current" ]; then
              echo "Another switch happened during the check; leaving it alone"
              exit 0
            fi
            target=$(readlink -f "$profile")
            reason=""
            if [ -n "$broken" ]; then
              reason="newly failing: $broken"
            elif [ "$(readlink -f /run/current-system)" != "$target" ]; then
              reason="the new version did not activate"
            fi

            if [ -z "$reason" ]; then
              # A switch also exits with an error when a unit was already failing before it.
              # Activation always rewrites the current-system link, so its age shows whether a switch ran.
              if [ "$(systemctl show --property=Result --value nixos-upgrade.service)" != success ] &&
                [ "$(stat --format=%Y /run/current-system)" -lt "$(stat --format=%Y "$state/units")" ]; then
                report "The NAS upgrade failed before switching, so the NAS stays on its current version"
              fi
              echo "Healthy after the upgrade"
              exit 0
            fi
            [ "$current" != "$previous" ] ||
              report "The NAS version did not change overnight, but there is a problem ($reason)"

            echo "Rolling back from $current to $previous: $reason"
            echo "$target" > "$rejected"
            generation=''${previous#system-}
            nix-env --profile "$profile" --switch-generation "''${generation%-link}"
            systemd-run --collect --wait --quiet --service-type=exec --unit=${health}-rollback \
              "$(readlink -f "$profile")/bin/switch-to-configuration" switch ||
              echo "The rollback switch reported an error"
            sleep 1m
            unhealthy > "$state/rollback-first" || true
            sleep 1m
            unhealthy > "$state/rollback-second" || true
            left=$(comm -12 "$state/rollback-first" "$state/rollback-second" | comm -23 - "$state/units" | paste -sd ' ')
            if [ -n "$left" ] || [ "$(readlink -f /run/current-system)" != "$(readlink -f "$profile")" ]; then
              report "The NAS upgrade broke ($reason) and rolling back did not fix it (still failing: ''${left:-activation})"
            fi
            report "The NAS upgrade was rolled back ($reason)"
          '';
        };
      in
      {
        systemd.services = {
          nixos-upgrade = {
            unitConfig = {
              OnSuccess = [ "${health}.service" ];
              OnFailure = [ "${health}.service" ];
            };
            serviceConfig = {
              ExecCondition = [ "${notRejected}/bin/${health}-not-rejected" ];
              ExecStartPre = [ "-${snapshot}/bin/${health}-snapshot" ];
            };
          };

          ${health} = {
            description = "Check services after an unattended upgrade and roll back if they broke";
            restartIfChanged = false;
            unitConfig = {
              X-StopOnRemoval = false;
              OnFailure = "nightly-repair@switch.service";
            };
            serviceConfig = {
              Type = "oneshot";
              ExecStart = "${check}/bin/${health}";
              TimeoutStartSec = "30min";
            };
          };
        };
      };
  };
}
