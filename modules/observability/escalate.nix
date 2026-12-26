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

            create_session() {
              jq -n --arg title "$1" --arg directory "$2" '{$title, location: {$directory}}' |
                xargs -0 opencode-web-api api session.create --data |
                jq -er .data.id
            }

            prompt_session() {
              jq -n --arg text "$2" '{$text, resume: true}' |
                xargs -0 opencode-web-api api session.prompt --param "sessionID=$1" --data >/dev/null
            }

            # Prints the session ID as soon as it is created, then prompts it; the exit status says whether the prompt landed.
            open_session() {
              local id
              id=$(retry create_session "$1" "$2") || return 1
              echo "$id"
              retry prompt_session "$id" "$3"
            }

            handoff() {
              if [ -n "$1" ]; then
                echo "Escalated to an agent, working on it now: $(link "$1")"
              else
                echo "No agent session could be opened, so this one needs you."
              fi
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
              id=$(open_session "''${2%%. *}" "$1" "$2"$'\n\n'"$3") || id=""
              retry inbox "$(bold_first_sentence "$2")"$'\n'"$(handoff "$id")"
              [ -n "$id" ]
            '';
          };

          escalateAlerts = pkgs.writeShellApplication {
            name = "escalate-alerts";
            runtimeInputs = runtimeInputs ++ [
              pkgs.curl
              pkgs.findutils
              config.programs.ssh.package
              config.systemd.package
            ];
            text = common + ''
              describe_unit() {
                local description
                if [ "$1" = ${config.networking.hostName} ]; then
                  description=$(systemctl show --property=Description --value -- "$2") || true
                else
                  description=$(ssh -n -o BatchMode=yes -o ConnectTimeout=5 "$1" \
                    "systemctl show --property=Description --value -- '$2'") || true
                fi
                echo "''${description:-$2}"
              }

              prometheus_up=1
              if ! alerts=$(curl -fsS --max-time 30 --retry 5 --retry-delay 60 --retry-all-errors \
                http://127.0.0.1:${toString config.services.prometheus.port}/api/v1/alerts |
                jq -c .data.alerts); then
                alerts='[{"state":"firing","labels":{"alertname":"monitoring","host":"${config.networking.hostName}"},"annotations":{
                  "message":"Monitoring on ${config.networking.hostName} has stopped answering. Other problems will go unnoticed until it is back."}}]'
                prometheus_up=0
              fi
              firing=$(jq -c '[.[] | select(.state == "firing")]' <<<"$alerts")

              if [ "$prometheus_up" = 1 ]; then
                if steady_hosts=$(curl -fsS --max-time 30 -G \
                  --data-urlencode 'query=count_over_time(node_load1[10m]) >= 9' \
                  "http://127.0.0.1:${toString config.services.prometheus.port}/api/v1/query" |
                  jq -r '[.data.result[].metric.host] | unique | join(" ")') &&
                  present_keys=$(curl -fsS --max-time 30 -G \
                  --data-urlencode 'query=last_over_time(ALERTS[10m])' \
                  "http://127.0.0.1:${toString config.services.prometheus.port}/api/v1/query" |
                  jq -c '.data.result[].metric | del(.__name__, .alertstate)' |
                  while read -r metric; do
                    printf ' %s/%s' "$(jq -r .host <<<"$metric")" "$(jq -cS . <<<"$metric" | sha256sum | cut -c1-16)"
                  done); then
                  monitoring_key=$(jq -cnS --arg host "${config.networking.hostName}" '{alertname: "monitoring", host: $host}' | sha256sum | cut -c1-16)
                  rm -f "$STATE_DIRECTORY/${config.networking.hostName}/$monitoring_key"
                  while read -r record; do
                    rel=''${record#"$STATE_DIRECTORY"/}
                    case " $steady_hosts " in
                      *" ''${rel%%/*} "*)
                        case "$present_keys" in
                          *" $rel"*) ;;
                          *) rm -f "$record" ;;
                        esac
                        ;;
                    esac
                  done < <(find "$STATE_DIRECTORY" -mindepth 2 -maxdepth 2 -type f)
                fi
              fi

              mapfile -t hosts < <(jq -r '[.[].labels.host] | unique[]' <<<"$firing")
              failed=0
              for host in "''${hosts[@]}"; do
                seen="$STATE_DIRECTORY/$host"
                mkdir -p "$seen"
                session=$(find "$seen" -type f -size +0 -printf '%T@ %p\n' | sort -n | tail -n 1 | cut -d' ' -f2- | xargs -r cat)
                new=() notes="" problems="" tasks="" title="" fresh=0

                while read -r alert; do
                  key=$(jq -cS .labels <<<"$alert" | sha256sum | cut -c1-16)
                  message=$(jq -r .annotations.message <<<"$alert")
                  unit=$(jq -r '.labels.name // empty' <<<"$alert")
                  if [ -n "$unit" ]; then
                    message=''${message//UNIT_DESCRIPTION/$(describe_unit "$host" "$unit")}
                  fi

                  if [ -n "$(tail -c 1 "$seen/$key" 2>/dev/null)" ]; then
                    if [ -n "$(find "$seen/$key" -mmin +1440)" ]; then
                      if retry inbox "Still broken: $(bold_first_sentence "$message")"$'\n'"$(handoff "$(cat "$seen/$key")")"; then
                        touch "$seen/$key"
                      else
                        failed=1
                      fi
                    fi
                    continue
                  fi

                  new+=("$key")
                  if [ ! -e "$seen/$key" ] || [ -n "$(find "$seen/$key" -mmin +1440 2>/dev/null)" ]; then
                    fresh=1
                  fi
                  title=''${title:-''${message%%. *}}
                  notes+="$(bold_first_sentence "$message")"$'\n'
                  problems+="$message"$'\n'
                  task=$(jq -r '.annotations.task // empty' <<<"$alert")
                  if [ -n "$task" ] && [[ "$tasks" != *"$task"* ]]; then
                    tasks+="$task"$'\n'
                  fi
                done < <(jq -c --arg host "$host" '.[] | select(.labels.host == $host)' <<<"$firing")

                [ "''${#new[@]}" -gt 0 ] || continue
                prompt="$problems$tasks"$'\n'${lib.escapeShellArg cfg.protocol}
                prompted=1
                if [ -z "$session" ] || ! retry prompt_session "$session" "$prompt"; then
                  prompted=0
                  if session=$(open_session "$title" /etc/nixos "$prompt"); then
                    prompted=1
                  fi
                fi
                for key in "''${new[@]}"; do
                  printf %s "$session" > "$seen/$key"
                  if [ "$prompted" = 0 ] && [ -n "$session" ]; then
                    printf '\n' >> "$seen/$key"
                  fi
                done
                if { [ -n "$session" ] || [ "$fresh" = 1 ]; } && ! retry inbox "$notes$(handoff "$session")"; then
                  # Age the records so the next run sends the message again without a second session.
                  for key in "''${new[@]}"; do
                    touch --date="25 hours ago" "$seen/$key"
                  done
                  failed=1
                fi
              done
              [ "$failed" = 0 ]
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
