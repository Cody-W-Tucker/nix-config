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
          persist=/var/lib/${health}
          rejected=$persist/rejected
          profile=/nix/var/nix/profiles/system
          navidrome_db=/var/lib/navidrome/navidrome.db
          navidrome_backup=$persist/navidrome.db

          kernel_of() {
            ls "$1/kernel-modules/lib/modules" 2>/dev/null | head -n 1
          }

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
            rm -f "$persist/pending" "$persist/rebooted-for" "$persist/previous" "$persist/units" "$persist/units.tmp" "$navidrome_backup" "$navidrome_backup.tmp" "$state/units" "$state/units-first" "$state/units-second"
            readlink "$profile" > "$state/generation" || rm -f "$state/generation"
            unhealthy > "$state/units-first" || true
            sleep 1m
            unhealthy > "$state/units-second" || true
            # Keep units seen in either sample, so one that fails on and off is not mistaken for new breakage.
            sort -u "$state/units-first" "$state/units-second" > "$state/units"
            # Persist across a reboot into the new kernel, which the check below may need.
            mkdir -p "$persist"
            cp "$state/units" "$persist/units.tmp" && mv "$persist/units.tmp" "$persist/units"
            previous=$(readlink "$profile")
            printf '%s\n' "$previous" > "$persist/previous"
            # A new Navidrome can migrate its DB irreversibly, so keep the pre-switch copy for a rollback.
            if [ -f "$navidrome_db" ]; then
              if (umask 077; ${pkgs.python3}/bin/python3 -c 'import sqlite3,sys; src=sqlite3.connect(f"file:{sys.argv[1]}?mode=ro",uri=True); dst=sqlite3.connect(sys.argv[2]); src.backup(dst); dst.close(); src.close()' "$navidrome_db" "$navidrome_backup.tmp"); then
                chmod 600 "$navidrome_backup.tmp" && mv "$navidrome_backup.tmp" "$navidrome_backup"
              else
                rm -f "$navidrome_backup.tmp"
              fi
            fi
          '';
        };
        check = pkgs.writeShellApplication {
          name = health;
          inherit runtimeInputs;
          text = common + ''
            mkdir -p "$state" "$persist"
            mode=''${1:-}
            report() {
              echo "$1" | tee "$state/summary"
              rm -f "$persist/pending" "$persist/rebooted-for" "$persist/previous" "$persist/units" "$persist/units.tmp" "$navidrome_backup" "$navidrome_backup.tmp"
              exit 1
            }
            restore_navidrome() {
              if [ -f "$navidrome_backup" ]; then
                systemctl stop navidrome.service || true
                cp "$navidrome_backup" "$navidrome_db"
                chown navidrome:media "$navidrome_db" || true
                chmod 600 "$navidrome_db" || true
                rm -f /var/lib/navidrome/navidrome.db-wal /var/lib/navidrome/navidrome.db-shm
              fi
            }
            another_switch() {
              [ "$(readlink "$profile")" = "$1" ] && return 0
              if [ "$(readlink "$profile")" = "$previous" ] && [ "$(cat "$persist/previous" 2>/dev/null)" = "$previous" ]; then
                restore_navidrome
              fi
              if [ "$(cat "$persist/rebooted-for" 2>/dev/null)" = "$target" ]; then
                rm -f "$persist/pending" "$persist/rebooted-for" "$persist/previous" "$persist/units" "$persist/units.tmp" "$navidrome_backup" "$navidrome_backup.tmp"
              fi
              echo "Another switch happened during the check; leaving it alone"
              exit 0
            }
            if [ "$mode" = boot ]; then
              [ -f "$persist/pending" ] || exit 0
              target=$(cat "$persist/pending")
              { [ -s "$persist/previous" ] && [ -e "$persist/units" ]; } ||
                report "The persisted pre-upgrade state is missing, so the rebooted upgrade cannot be judged"
              previous=$(cat "$persist/previous")
              current=$(readlink "$profile")
              [ "$(readlink -f "$profile")" = "$target" ] || {
                [ "$(readlink "$profile")" = "$previous" ] && restore_navidrome
                report "Rebooted after the upgrade but the bootloader did not start $target"
              }
            else
              if [ ! -e "$state/generation" ]; then
                echo "No upgrade ran"
                exit 0
              fi
              previous=$(cat "$state/generation")
              current=$(readlink "$profile")
              target=$(readlink -f "$profile")
            fi
            rm -f "$state/generation" "$state/summary"
            if [ "$mode" = boot ]; then
              cp "$persist/units" "$state/units"
            elif [ ! -e "$state/units" ]; then
              report "The pre-upgrade service state is missing, so the upgrade cannot be judged"
            fi

            sleep 2m
            unhealthy > "$state/first"
            sleep 1m
            unhealthy > "$state/second"
            broken=$(comm -12 "$state/first" "$state/second" | comm -23 - "$state/units" | paste -sd ' ')

            another_switch "$current"
            reason=""
            if [ -n "$broken" ]; then
              reason="newly failing: $broken"
            elif [ "$(readlink -f /run/current-system)" != "$target" ]; then
              reason="the new version did not activate"
            fi

            if [ -z "$reason" ]; then
              if [ "$mode" = boot ] && [ "$current" = "$previous" ]; then
                report "The NAS upgrade was rolled back"
              fi
              # A switch also exits with an error when a unit was already failing before it.
              # Activation always rewrites the current-system link, so its age shows whether a switch ran.
              if [ "$mode" != boot ] &&
                [ "$(systemctl show --property=Result --value nixos-upgrade.service)" != success ] &&
                [ "$(stat --format=%Y /run/current-system)" -lt "$(stat --format=%Y "$state/units")" ]; then
                report "The NAS upgrade failed before switching, so the NAS stays on its current version"
              fi
              rm -f "$persist/pending" "$persist/rebooted-for" "$persist/previous" "$persist/units" "$persist/units.tmp" "$navidrome_backup" "$navidrome_backup.tmp"
              echo "Healthy after the upgrade"
              exit 0
            fi

            # A switch cannot load the new kernel, so new-kernel modules (e.g. a new NVIDIA driver) mismatch the running kernel. Reboot into the new system and judge it there, once per target.
            running_kernel=$(uname -r)
            target_kernel=$(kernel_of "$target")
            if [ -n "$target_kernel" ] && [ "$running_kernel" != "$target_kernel" ] && [ "$(cat "$persist/rebooted-for" 2>/dev/null)" != "$target" ]; then
              echo "Rebooting into the new kernel $target_kernel (running $running_kernel) before judging the upgrade: $reason"
              echo "$target" > "$persist/pending"
              echo "$target" > "$persist/rebooted-for"
              sync
              systemctl reboot
              exit 0
            fi
            [ "$current" != "$previous" ] ||
              report "The NAS version did not change overnight, but there is a problem ($reason)"

            echo "Rolling back from $current to $previous: $reason"
            echo "$target" > "$rejected"
            rm -f "$persist/pending"
            restore_navidrome
            generation=''${previous#system-}
            nix-env --profile "$profile" --switch-generation "''${generation%-link}"
            systemd-run --collect --wait --quiet --service-type=exec --unit=${health}-rollback \
              "$(readlink -f "$profile")/bin/switch-to-configuration" switch ||
              echo "The rollback switch reported an error"
            previous_target=$(readlink -f "$profile")
            if [ "$(kernel_of "$previous_target")" != "$running_kernel" ] && [ "$(cat "$persist/rebooted-for" 2>/dev/null)" != "$previous_target" ]; then
              echo "Rebooting into the rolled-back kernel $(kernel_of "$previous_target") to verify the rollback"
              echo "$previous_target" > "$persist/pending"
              echo "$previous_target" > "$persist/rebooted-for"
              sync
              systemctl reboot
              exit 0
            fi
            sleep 1m
            unhealthy > "$state/rollback-first" || true
            sleep 1m
            unhealthy > "$state/rollback-second" || true
            left=$(comm -12 "$state/rollback-first" "$state/rollback-second" | comm -23 - "$state/units" | paste -sd ' ')
            another_switch "$previous"
            rm -f "$persist/pending" "$persist/rebooted-for" "$persist/previous" "$persist/units" "$persist/units.tmp" "$navidrome_backup" "$navidrome_backup.tmp"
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

          "${health}-boot" = {
            description = "Re-check services after rebooting into an unattended upgrade";
            restartIfChanged = false;
            wantedBy = [ "multi-user.target" ];
            unitConfig = {
              ConditionPathExists = "/var/lib/${health}/pending";
              X-StopOnRemoval = false;
              OnFailure = "nightly-repair@switch.service";
            };
            serviceConfig = {
              Type = "oneshot";
              ExecStart = "${check}/bin/${health} boot";
              TimeoutStartSec = "30min";
            };
          };
        };
      };
  };
}
