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

          clear_persist_state() {
            rm -f "$persist/pending" "$persist/rollback" "$persist/previous" "$persist/units" "$persist/units.tmp"
          }
        '';
        notRejected = pkgs.writeShellApplication {
          name = "${health}-not-rejected";
          inherit runtimeInputs;
          text = ''
            if [ -e /var/lib/${health}/pending ]; then
              echo "Waiting for post-boot verification before another upgrade"
              exit 1
            fi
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
            clear_persist_state
            rm -f "$state/units" "$state/units-first" "$state/units-second"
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
            cp "$persist/previous" "$state/generation"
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
        check = pkgs.writeShellApplication {
          name = health;
          inherit runtimeInputs;
          text = common + ''
            mkdir -p "$state" "$persist"
            mode=''${1:-}
            booted=$(readlink -f /run/booted-system)
            report() {
              echo "$1" | tee "$state/summary"
              clear_persist_state
              exit 1
            }
            report_keep() {
              echo "$1" | tee "$state/summary"
              exit 1
            }
            needs_reboot() {
              local item
              for item in kernel initrd kernel-modules; do
                [ "$(readlink -f "$1/$item" 2>/dev/null)" != "$(readlink -f "$2/$item" 2>/dev/null)" ] && return 0
              done
              return 1
            }
            resolve_previous() {
              readlink -f "$(dirname "$profile")/$previous"
            }
            another_switch() {
              [ "$(readlink "$profile")" = "$1" ] && return 0
              clear_persist_state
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
              if [ "$booted" != "$target" ]; then
                if [ "$booted" = "$(resolve_previous)" ]; then
                  generation=''${previous#system-}
                  nix-env --profile "$profile" --switch-generation "''${generation%-link}" ||
                    report_keep "The bootloader did not start $target and $previous could not be restored"
                  previous_target=$(readlink -f "$profile")
                  "$previous_target/bin/switch-to-configuration" boot ||
                    report_keep "The bootloader did not start $target and $previous could not be staged"
                  if [ "$target" != "$previous_target" ]; then
                    echo "$target" > "$rejected"
                  fi
                  report "The bootloader did not start $target; $previous_target is the boot default again"
                fi
                report_keep "Rebooted after the upgrade but the bootloader did not start $target"
              fi
            else
              if [ ! -e "$state/generation" ]; then
                built=$(readlink -f /nix/var/nix/gcroots/nightly-build/nas || true)
                if [ -e "$persist/pending" ] || { [ -n "$built" ] && [ "$built" = "$(cat "$rejected" 2>/dev/null)" ]; }; then
                  exit 0
                fi
                if ! ${checkoutIsPushed}/bin/nixos-upgrade-checkout-is-pushed >/dev/null 2>&1; then
                  exit 0
                fi
                report "The NAS upgrade failed before switching: missing snapshot"
              fi
              previous=$(cat "$state/generation")
              current=$(readlink "$profile")
              target=$(readlink -f "$profile")
              if needs_reboot "$target" "$booted"; then
                echo "$target" > "$persist/pending"
              fi
            fi
            rm -f "$state/generation" "$state/summary"
            if [ "$mode" = boot ]; then
              cp "$persist/units" "$state/units"
            elif [ ! -e "$state/units" ]; then
              report_keep "The pre-upgrade service state is missing, so the upgrade cannot be judged"
            fi

            if [ "$mode" != boot ] && needs_reboot "$target" "$booted"; then
              waited=0
              while [ -e /run/systemd/shutdown/scheduled ] && [ "$waited" -lt 120 ]; do
                sleep 5s
                waited=$((waited + 5))
              done
              [ ! -e /run/systemd/shutdown/scheduled ] || exit 0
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

            # A live switch since boot can make the last good system newer than the booted one.
            if [ "$mode" != boot ] && [ -z "$broken" ] && needs_reboot "$target" "$booted" &&
              { [ "$(readlink -f /run/current-system)" = "$(resolve_previous)" ] || [ "$booted" = "$(resolve_previous)" ]; }; then
              generation=''${previous#system-}
              nix-env --profile "$profile" --switch-generation "''${generation%-link}" ||
                report_keep "The reboot into $target did not happen and $previous could not be restored"
              "$(readlink -f "$profile")/bin/switch-to-configuration" boot ||
                report_keep "The reboot into $target did not happen and $previous could not be staged as the boot default"
              rm -f "$persist/pending"
              echo "The reboot into $target did not happen; the next upgrade will try again"
              exit 0
            fi

            if [ -z "$reason" ]; then
              if [ "$mode" = boot ] && [ "$target" = "$(resolve_previous)" ] && [ -f "$persist/rollback" ]; then
                report "The NAS upgrade was rolled back"
              fi
              # A switch also exits with an error when a unit was already failing before it.
              # Activation always rewrites the current-system link, so its age shows whether a switch ran.
              if [ "$mode" != boot ] &&
                [ "$(systemctl show --property=Result --value nixos-upgrade.service)" != success ] &&
                [ "$(stat --format=%Y /run/current-system)" -lt "$(stat --format=%Y "$state/units")" ]; then
                report "The NAS upgrade failed before switching, so the NAS stays on its current version"
              fi
              clear_persist_state
              echo "Healthy after the upgrade"
              exit 0
            fi

            if [ "$mode" = boot ]; then
              if [ "$target" = "$(resolve_previous)" ]; then
                report "The NAS upgrade broke ($reason) and rolling back did not fix it"
              fi
            elif [ "$current" = "$previous" ]; then
              report "The NAS version did not change overnight, but there is a problem ($reason)"
            fi

            echo "Rolling back from $current to $previous: $reason"
            echo "$target" > "$rejected"
            generation=''${previous#system-}
            nix-env --profile "$profile" --switch-generation "''${generation%-link}" ||
              report_keep "The NAS upgrade broke ($reason) and rolling back did not fix it (the rollback switch failed)"
            if [ "$mode" = boot ]; then
              previous_target=$(readlink -f "$profile")
              "$previous_target/bin/switch-to-configuration" boot ||
                report_keep "The NAS upgrade broke ($reason) and the previous generation could not be staged"
              touch "$persist/rollback"
              echo "$previous_target" > "$persist/pending"
              systemctl reboot
              exit 0
            fi
            systemd-run --collect --wait --quiet --service-type=exec --unit=${health}-rollback \
              "$(readlink -f "$profile")/bin/switch-to-configuration" switch ||
              report_keep "The NAS upgrade broke ($reason) and rolling back did not fix it (the rollback switch failed)"
            another_switch "$previous"
            sleep 1m
            unhealthy > "$state/rollback-first" || true
            sleep 1m
            unhealthy > "$state/rollback-second" || true
            left=$(comm -12 "$state/rollback-first" "$state/rollback-second" | comm -23 - "$state/units" | paste -sd ' ')
            another_switch "$previous"
            clear_persist_state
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
              ExecCondition = [
                "${notRejected}/bin/${health}-not-rejected"
                "${checkoutIsPushed}/bin/nixos-upgrade-checkout-is-pushed"
              ];
              ExecStartPre = [ "${snapshot}/bin/${health}-snapshot" ];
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
