{ den, ... }:
{
  den.default.includes = [ den.aspects.escalate.problems ];

  den.aspects = {
    nas.includes = [ den.aspects.escalate ];

    escalate = {
      meta.need = "When something breaks, an agent starts on it and I get one plain message with a link to follow along.";

      nixos =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          inherit (config.codyos.site) domain user;
          cfg = config.codyos.escalate;
          runtimeInputs = [
            pkgs.coreutils
            pkgs.jq
          ];

          common = ''
            web=https://opencode.${domain}

            retry() {
              local attempt
              for attempt in 1 2 3 4 5; do
                "$@" && return 0
                [ "$attempt" = 5 ] || sleep 30
              done
              return 1
            }

            link() {
              echo "$web/server/$(printf %s "$web" | basenc --base64url -w0 | tr -d =)/session/$1"
            }

            bold_first_sentence() {
              local first=''${1%%. *}
              printf '**%s**%s' "$first" "''${1#"$first"}"
            }

            # Callers choose the IDs, so repeating a call never opens a second session or sends a prompt twice.
            new_id() {
              echo "$1_escalate_$(date +%s%N)"
            }

            # shellcheck disable=SC2329 # Called through retry.
            prompt_session() {
              jq -n --arg id "$1" --arg title "$2" --arg directory "$3" '{$id, $title, location: {$directory}}' |
                xargs -0 opencode-web-api api session.create --data >/dev/null &&
                jq -n --arg id "$5" --arg text "$4" '{$id, $text, resume: true}' |
                xargs -0 opencode-web-api api session.prompt --param "sessionID=$1" --data >/dev/null
            }

            # hand_over <session> <title> <directory> <prompt>
            hand_over() {
              retry prompt_session "$@" "$(new_id msg)"
            }
          '';

          escalate = pkgs.writeShellApplication {
            name = "escalate";
            inherit runtimeInputs;
            text = common + ''
              if [ $# -ne 3 ]; then
                echo "usage: escalate <directory> <message> <instructions>" >&2
                exit 2
              fi
              session=$(new_id ses)
              status=0
              outcome="Escalated to an agent, working on it now: $(link "$session")"
              hand_over "$session" "''${2%%. *}" "$1" "$2"$'\n\n'"$3" || {
                status=1
                outcome="No agent could be reached, so this one needs you."
              }
              retry inbox "$(bold_first_sentence "$2")"$'\n'"$outcome"
              exit "$status"
            '';
          };

          escalateAlerts = pkgs.writeShellApplication {
            name = "escalate-alerts";
            runtimeInputs = runtimeInputs ++ [
              pkgs.curl
              pkgs.findutils
              pkgs.gnugrep
              config.programs.ssh.package
              config.systemd.package
            ];
            text = common + ''
              # Every problem has a directory holding `handed` once the agent has it and `told` once Cody
              # does. Each run does whatever is still missing. Beside it, `.try-*` marks each time an agent
              # got the problem and `.stopped` when Cody last heard that agents no longer do.
              here=${config.networking.hostName}
              api=http://127.0.0.1:${toString config.services.prometheus.port}/api/v1

              query() {
                curl -fsS --max-time 30 --get --data-urlencode "query=$1" "$api/query" | jq -c '.data.result[].metric'
              }

              directory_for() {
                jq -r '"\(.host)/\(.alertname)"' <<<"$1" | tr '\n' -
                jq -cS . <<<"$1" | sha256sum | cut -c1-16
              }

              told_today() {
                [ -n "$(find "$1" -name told -mmin -1440)" ]
              }

              describe_unit() {
                local description
                if [ "$1" = "$here" ]; then
                  description=$(systemctl show --property=Description --value -- "$2") || true
                else
                  description=$(ssh -n -o BatchMode=yes -o ConnectTimeout=5 "$1" \
                    "systemctl show --property=Description --value -- '$2'") || true
                fi
                echo "''${description:-$2}"
              }

              tried_out() {
                [ ! -e "$1/handed" ] && { [ -e "$1.stopped" ] ||
                  [ "$(find "$host" -path "$1.try-*" -printf . | wc -c)" -ge 3 ]; }
              }

              cd "$STATE_DIRECTORY"
              find . -name '*.try-*' -mmin +1440 -delete
              if firing=$(curl -fsS --max-time 30 --retry 5 --retry-delay 60 --retry-all-errors "$api/alerts" |
                jq -c '[.data.alerts[] | select(.state == "firing")]'); then
                rm -rf ./*/monitoring-*/
                # A problem is over once its host has reported steadily without it. A sleeping host or a
                # Prometheus that just restarted says nothing either way.
                if steady=$(query 'count_over_time(node_load1[10m]) >= 9' | jq -r .host) &&
                  present=$(query 'last_over_time(ALERTS[10m])' | jq -c 'del(.__name__, .alertstate)' |
                    while read -r labels; do directory_for "$labels"; done); then
                  for host in $steady; do
                    for problem in "$host"/*/; do
                      grep -qxF -- "''${problem%/}" <<<"$present" || rm -rf -- "$problem"
                    done
                  done
                fi
              else
                firing=$(jq -nc --arg host "$here" '[{labels: {alertname: "monitoring", $host}, annotations: {
                  message: "Monitoring on \($host) has stopped answering. Other problems will go unnoticed until it is back."}}]')
              fi

              status=0
              for host in $(jq -r '[.[].labels.host] | unique[]' <<<"$firing"); do
                # The session outlives its problems by a day, so one that keeps coming back stays in it.
                mkdir -p "$host"
                if [ -z "$(find "$host" -mindepth 1 \( -type d -o -name session -mmin -1440 \))" ]; then
                  new_id ses > "$host/session"
                fi
                session=$(<"$host/session")
                open=() messages=() waiting=() title="" problems="" tasks="" stopped=() stopped_notes=""

                while read -r alert; do
                  problem=$(directory_for "$(jq -c .labels <<<"$alert")")
                  if [ ! -d "$problem" ]; then
                    find "$host" -path "$problem.stopped" -mmin +1440 -delete
                    mkdir "$problem"
                  fi
                  if [ -e "$problem/handed" ] && told_today "$problem"; then
                    continue
                  fi
                  if tried_out "$problem" && [ -n "$(find "$host" -path "$problem.stopped" -mmin -1440)" ]; then
                    continue
                  fi

                  message=$(jq -r .annotations.message <<<"$alert")
                  unit=$(jq -r '.labels.name // empty' <<<"$alert")
                  if [ -n "$unit" ]; then
                    message=''${message//UNIT_DESCRIPTION/$(describe_unit "$host" "$unit")}
                  fi
                  if tried_out "$problem"; then
                    stopped+=("$problem")
                    if [ -e "$problem.stopped" ]; then
                      stopped_notes+="Still broken: "
                    fi
                    stopped_notes+="$(bold_first_sentence "$message")"$'\n'
                    continue
                  fi
                  open+=("$problem")
                  messages+=("$message")
                  if [ ! -e "$problem/handed" ]; then
                    waiting+=("$problem")
                    title=''${title:-''${message%%. *}}
                    problems+="$message"$'\n'
                    task=$(jq -r '.annotations.task // empty' <<<"$alert")
                    if [ -n "$task" ] && [[ "$tasks" != *"$task"* ]]; then
                      tasks+="$task"$'\n'
                    fi
                  fi
                done < <(jq -c --arg host "$host" '.[] | select(.labels.host == $host)' <<<"$firing")

                outcome="Escalated to an agent, working on it now: $(link "$session")"
                if [ "''${#waiting[@]}" -gt 0 ]; then
                  if hand_over "$session" "$title" /etc/nixos "$problems$tasks"$'\n'${lib.escapeShellArg cfg.protocol}; then
                    touch "$host/session"
                    for problem in "''${waiting[@]}"; do
                      touch "$problem/handed" "$problem.try-$(date +%s)"
                      rm -f "$problem/told"
                    done
                  else
                    status=1
                    outcome="No agent could be reached yet. The link follows once one starts."
                  fi
                fi

                notes="" due=()
                for i in "''${!open[@]}"; do
                  problem=''${open[i]}
                  if told_today "$problem"; then
                    continue
                  fi
                  due+=("$problem")
                  if [ -e "$problem/told" ]; then
                    notes+="Still broken: "
                  fi
                  notes+="$(bold_first_sentence "''${messages[i]}")"$'\n'
                done
                if [ -n "$notes" ]; then
                  notes+="$outcome"$'\n'
                fi
                if [ -n "$stopped_notes" ]; then
                  notes+="''${stopped_notes}This keeps coming back after being fixed, so it needs you: $(link "$session")"
                fi
                if [ -n "$notes" ]; then
                  if retry inbox "''${notes%$'\n'}"; then
                    for problem in "''${due[@]}"; do touch "$problem/told"; done
                    for problem in "''${stopped[@]}"; do touch "$problem.stopped" "$host/session"; done
                  else
                    status=1
                  fi
                fi
              done
              exit "$status"
            '';
          };
        in
        {
          codyos.escalate = {
            protocol = "Figure out why and fix it. Merge the fix if it's obvious; otherwise ask me here.";

            problems = {
              service-failed = {
                when = ''node_systemd_unit_state{state="failed", name!~"${lib.concatStringsSep "|" cfg.handledUnits}"} == 1'';
                for = "1h";
                message = "UNIT_DESCRIPTION failed on {{ $labels.host }}. {{ $labels.name }} has been in a failed state for over an hour.";
              };
              system-degraded = {
                when = ''node_systemd_system_running == 0 unless on (host) node_systemd_unit_state{state="failed"} == 1'';
                for = "1h";
                message = "{{ $labels.host }} reports a degraded system. It has done so for over an hour with no failed service to explain it.";
                task = "No unit may show as failed. Check for startup ordering loops.";
              };
              reporting-stopped = {
                when = ''up{job="server"} == 0'';
                for = "15m";
                message = "{{ $labels.host }} has stopped reporting its health. Failed services and disk problems there will go unnoticed until it is back.";
              };
            };
          };

          services.prometheus.rules = [
            (builtins.toJSON {
              groups = [
                {
                  name = "escalate";
                  rules = lib.mapAttrsToList (alert: problem: {
                    inherit alert;
                    inherit (problem) for;
                    expr = problem.when;
                    annotations = { inherit (problem) message task; };
                  }) cfg.problems;
                }
              ];
            })
          ];

          systemd = {
            services.escalate = {
              description = "Hand new problems to an agent";
              after = [ "network-online.target" ];
              wants = [ "network-online.target" ];
              path = [
                "/etc/profiles/per-user/${user.name}"
                "/run/current-system/sw"
              ];
              serviceConfig = {
                Type = "oneshot";
                User = user.name;
                StateDirectory = "escalate";
                ExecStart = "${escalateAlerts}/bin/escalate-alerts";
                TimeoutStartSec = "30min";
              };
            };
            timers.escalate = {
              wantedBy = [ "timers.target" ];
              timerConfig.OnCalendar = "*:0/5";
            };
          };

          environment.systemPackages = [ escalate ];
        };

      provides.problems.nixos =
        { lib, ... }:
        let
          inherit (lib) mkOption types;
        in
        {
          options.codyos.escalate = {
            protocol = mkOption {
              type = types.str;
              description = "Instructions every escalated problem ends with.";
            };
            handledUnits = mkOption {
              type = types.listOf types.str;
              default = [ ];
              description = "Regular expressions for units whose failure has its own problem or repair session, so the general failed-service problem skips them.";
            };
            problems = mkOption {
              default = { };
              description = "Problems handed to an agent, declared next to the feature they watch.";
              type = types.attrsOf (
                types.submodule {
                  options = {
                    when = mkOption {
                      type = types.str;
                      description = "PromQL expression that returns a series, with its `host` label, while the problem exists.";
                    };
                    for = mkOption {
                      type = types.str;
                      default = "0s";
                      description = "How long the problem must last before it counts.";
                    };
                    message = mkOption {
                      type = types.str;
                      description = "What Cody and the agent are told, as a Prometheus template. The first sentence is the headline; UNIT_DESCRIPTION becomes the failed unit's description.";
                    };
                    task = mkOption {
                      type = types.str;
                      default = "";
                      description = "Extra instructions for the agent, ahead of the shared protocol.";
                    };
                  };
                }
              );
            };
          };
        };
    };
  };
}
