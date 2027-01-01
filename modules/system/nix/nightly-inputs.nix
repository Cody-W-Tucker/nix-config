{ den, ... }:
let
  lastSuccess = "/var/lib/nightly-inputs";
in
{
  den.aspects.nightly-inputs = {
    meta.need = {
      experience = "Flake inputs update, validate and merge by themselves, and I only hear about it when one breaks.";
      objectives =
        { pkgs, ... }:
        let
          updated = scope: schedule: maxHours: {
            type = "freshness";
            notifyOnly = true;
            indicator.probe = pkgs.writeShellApplication {
              name = "${scope}-inputs-updated";
              runtimeInputs = [ pkgs.coreutils ];
              text = "echo $((($(date +%s) - $(stat -c %Y ${lastSuccess}/${scope})) / 3600))";
            };
            interval = "15m";
            target.max = maxHours;
            summary = "The ${schedule} update of ${scope} flake inputs hasn't finished on schedule.";
            runbook = "The reading is hours since the update last merged, or found nothing to update. Read journalctl -u nightly-inputs@${scope}. A run is skipped while an older update/flake-inputs-${scope}- branch is unfinished: list those with git -C /etc/nixos branch --list 'update/flake-inputs-${scope}-*'.";
          };
        in
        {
          own-inputs-updated = updated "own" "nightly" 30;
          upstream-inputs-updated = updated "upstream" "weekly" 192;
        };
    };
    includes = [
      den.aspects.escalate
      den.aspects.nightly-repair
    ];

    nixos =
      { config, pkgs, ... }:
      let
        inherit (config.codyos.site) user;
        nightlyInputs = pkgs.writeShellApplication {
          name = "nightly-inputs";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.gnugrep
            pkgs.gnused
            pkgs.jq
          ];
          text = ''
            scope=$1
            started=$(date +%s)
            prefix="update/flake-inputs-$scope-"
            branch="$prefix$(date +%Y%m%d)"
            tree="$HOME/worktrees/codyos/$branch"
            cd /etc/nixos

            unfinished=$(git for-each-ref --format='%(refname:short)' "refs/heads/$prefix*")
            if [ -n "$unfinished" ]; then
              export BOARD_SESSION="nightly-inputs-$scope" BOARD_FROM=nightly-inputs
              if asked=$(board asked) &&
                [ -z "$(jq -c 'select(.state == "open")' <<<"$asked")" ]; then
                first=$(printf '%s' "$unfinished" | head -n 1)
                title=$(printf 'Finish or remove %s?' "$first" | cut -c1-180)
                sent=0
                task=$(board ask "$title" \
                  <<<"Tonight's update of $scope flake inputs was skipped because that branch is still unfinished. Updates resume once it is gone. No agent reads answers to this one. Skipped on $(date '+%B %-d').") || sent=$?
                [ -n "$task" ] || [ "$sent" = 4 ]
              fi
              exit 0
            fi

            kata start "$branch" "$tree"
            cd "$tree"
            mapfile -t inputs < <(jq -r --arg scope "$scope" '
              def isOwn($o):
                (if ($o.owner | type) == "string" then ($o.owner | ascii_downcase) else "" end) == "cody-w-tucker"
                or (if ($o.url | type) == "string" then (($o.url | ascii_downcase) | test("(^|[@/])github\\.com[/:]cody-w-tucker/")) else false end);
              .nodes as $nodes | $nodes.root.inputs | to_entries[] |
              select((.value | type) == "string") |
              select(isOwn(($nodes[.value].original // {})) == ($scope == "own")) |
              .key' flake.lock)
            if [ "''${#inputs[@]}" -eq 0 ]; then
              echo "flake.lock lists no $scope inputs" >&2
              exit 1
            fi
            echo "Updating: ''${inputs[*]}"
            nix flake update "''${inputs[@]}"
            what="Cody's own project inputs"
            if [ "$scope" = upstream ]; then
              what="the upstream flake inputs and external packages"
              nix run .#update-external-packages
            fi
            if [ -z "$(git status --porcelain)" ]; then
              echo "Already current"
              cd /etc/nixos
              git worktree remove "$tree"
              git branch -D "$branch"
              touch "${lastSuccess}/$scope"
              exit 0
            fi
            git commit --message "chore(flake): update $what" -- flake.lock packages
            if [ -n "$(git status --porcelain)" ]; then
              echo "The update changed files outside flake.lock and packages:" >&2
              git status --short >&2
              exit 1
            fi

            nix run .#host-build || echo "The warm build failed; the pipeline's lint step reports it"

            remaining=$((10800 - ($(date +%s) - started) - 60))
            if [ "$remaining" -le 0 ]; then
              echo "No time remains in the 3h service budget for No Mistakes" >&2
              exit 1
            fi
            report=$(no-mistakes axi run --wait "''${remaining}s" --intent "Update $what, keeping the intended upgrades and both host builds. Never activate.") || true
            printf '%s\n' "$report" >&2
            if ! grep -qx 'outcome: checks-passed' <<<"$report"; then
              echo "No Mistakes stopped at: $(sed -nE 's/^ *step: //p; s/^(outcome: .*)/\1/p' <<<"$report" | tail -n 1)" >&2
              exit 1
            fi
            if ! grep -qE '^ +lint,completed,0,' <<<"$report" ||
              grep -qE 'automatic_skips|override_reason:' <<<"$report"; then
              echo "No Mistakes passed without a complete host build" >&2
              exit 1
            fi
            head=$(sed -nE 's/^  head_sha: "?([0-9a-f]{40})"?$/\1/p' <<<"$report")
            number=$(sed -nE 's#^  pr: "?https://github\.com/.*/pull/([0-9]+)"?$#\1#p' <<<"$report")

            if [ -z "$head" ] || [ -z "$number" ] || [[ "$head" == *$'\n'* ]] || [[ "$number" == *$'\n'* ]] ||
              ! grep -qxE '[0-9a-f]{40}' <<<"$head" || ! grep -qxE '[0-9]+' <<<"$number"; then
              echo "No Mistakes report lacks exactly one PR number and head SHA" >&2
              exit 1
            fi

            kata land "$number" "$head"
            cd /etc/nixos
            touch "${lastSuccess}/$scope"
            kata remove "$branch" "$head"
          '';
        };
        updateFailed = pkgs.writeShellApplication {
          name = "nightly-inputs-failed";
          runtimeInputs = [
            pkgs.git
            config.services.kintsugi.package
          ];
          text = builtins.readFile ./nightly-inputs-failed.sh;
        };
      in
      {
        codyos.escalate.handledUnits = [ "nightly-inputs@.*" ];

        systemd = {
          tmpfiles.rules = [
            "d ${lastSuccess} 0755 ${user.name} users - -"
            "f ${lastSuccess}/own 0644 ${user.name} users - -"
            "f ${lastSuccess}/upstream 0644 ${user.name} users - -"
          ];

          services = {
            "nightly-inputs@" = {
              description = "Update, validate and merge flake inputs (%i)";
              after = [ "network-online.target" ];
              wants = [ "network-online.target" ];
              restartIfChanged = false;
              unitConfig = {
                X-StopOnRemoval = false;
                OnFailure = "nightly-inputs-failed@%i.service";
              };
              path = [
                "/etc/profiles/per-user/${user.name}"
                "/run/current-system/sw"
              ];
              serviceConfig = {
                Type = "oneshot";
                User = user.name;
                ExecStart = "${nightlyInputs}/bin/nightly-inputs %i";
                TimeoutStartSec = "3h";
                UMask = "0077";
                Nice = 19;
                IOSchedulingClass = "idle";
              };
            };

            "nightly-inputs-failed@" = {
              description = "Open a repair session for a failed flake input update (%i)";
              restartIfChanged = false;
              unitConfig.X-StopOnRemoval = false;
              path = [
                "/etc/profiles/per-user/${user.name}"
                "/run/current-system/sw"
              ];
              serviceConfig = {
                Type = "oneshot";
                User = user.name;
                ExecStart = "${updateFailed}/bin/nightly-inputs-failed %i";
                TimeoutStartSec = "15min";
              };
            };

            "nightly-inputs@upstream" = {
              overrideStrategy = "asDropin";
              enableDefaultPath = false;
              after = [ "nightly-inputs@own.service" ];
            };

            nightly-build.after = [
              "nightly-inputs@own.service"
              "nightly-inputs@upstream.service"
            ];
          };

          timers = {
            "nightly-inputs@own" = {
              wantedBy = [ "timers.target" ];
              timerConfig.OnCalendar = "01:00";
            };
            "nightly-inputs@upstream" = {
              wantedBy = [ "timers.target" ];
              timerConfig.OnCalendar = "Fri 02:00";
            };
          };
        };
      };
  };
}
