{ den, ... }:
{
  den.aspects.nightly-inputs = {
    meta.need = "Flake inputs update, validate and merge by themselves, and I only hear about it when one breaks.";
    includes = [ den.aspects.nightly-repair ];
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
              inbox "Skipped tonight's flake update: $unfinished is still unfinished. Finish or remove it to resume updates."
              exit 0
            fi

            project start "$branch" "$tree"
            cd "$tree"
            nix flake update
            nix run .#update-external-packages
            if [ -z "$(git status --porcelain)" ]; then
              echo "Already current"
              project remove "$branch" "$(git rev-parse HEAD)"
              exit 0
            fi
            git commit --message "chore(flake): update inputs and external packages" -- flake.lock packages
            if [ -n "$(git status --porcelain)" ]; then
              echo "The update changed files outside flake.lock and packages:" >&2
              git status --short >&2
              exit 1
            fi

            nix run .#host-build || echo "The warm build failed; the host-build gate reports it"

            remaining=$((10800 - ($(date +%s) - started) - 60))
            if [ "$remaining" -le 0 ]; then
              echo "No time remains in the 3h service budget for No Mistakes" >&2
              exit 1
            fi
            report=$(no-mistakes axi run --wait "''${remaining}s" --intent "Update the flake inputs and external packages, keeping the intended upgrades and both host builds. Never activate." | tee /dev/stderr)
            if ! grep -qx 'outcome: checks-passed' <<<"$report"; then
              echo "No Mistakes stopped at: $(sed -nE 's/^ *step: //p; s/^(outcome: .*)/\1/p' <<<"$report" | tail -n 1)" >&2
              exit 1
            fi
            if ! grep -qE '^ +gate\.lint\.host-build,completed,0,' <<<"$report" ||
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

            project finish "$number" "$head"
            cd /etc/nixos
            project remove "$branch" "$head"
          '';
        };
      in
      {
        systemd = {
          services."nightly-inputs@" = {
            description = "Update, validate and merge flake inputs (%i)";
            after = [ "network-online.target" ];
            wants = [ "network-online.target" ];
            restartIfChanged = false;
            unitConfig = {
              X-StopOnRemoval = false;
              OnFailure = "nightly-repair@%i.service";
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

          timers."nightly-inputs@all" = {
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = "Fri 02:00";
              Persistent = true;
            };
          };

          services.nightly-build.after = [ "nightly-inputs@all.service" ];
        };
      };
  };
}
