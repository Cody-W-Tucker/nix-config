query() {
  curl -fsS --max-time 30 --get --data-urlencode "query=$1" "$PROMETHEUS_API/query" | jq -c '.data.result[].metric'
}

directory_for() {
  jq -r '"\(.host)/\(.alertname)"' <<<"$1" | tr '\n' -
  jq -cS . <<<"$1" | sha256sum | cut -c1-16
}

handed_to_agent() {
  [ -e "$1/handed-to-agent" ] || [ -e "$1/handed" ]
}

told_cody() {
  [ -e "$1/told-cody" ] || [ -e "$1/told" ]
}

left_to_cody_marker() {
  [ -e "$1.left-to-cody" ] || [ -e "$1.stopped" ]
}

told_cody_today() {
  [ -n "$(find "$1" \( -name told-cody -o -name told \) -mmin -1440)" ]
}

describe_unit() {
  local description
  if [ "$1" = "$HOST_NAME" ]; then
    description=$(systemctl show --property=Description --value -- "$2") || true
  else
    description=$(ssh -n -o BatchMode=yes -o ConnectTimeout=5 "$1" \
      "systemctl show --property=Description --value -- '$2'") || true
  fi
  echo "${description:-$2}"
}

used_up_agent_tries() {
  ! handed_to_agent "$1" && { left_to_cody_marker "$1" ||
    [ "$(find "$host" \( -path "$1.agent-try-*" -o -path "$1.try-*" \) -printf . | wc -c)" -ge 3 ]; }
}

forget_recovered_problems() {
  local steadily_reporting_hosts recent_problems host problem
  if steadily_reporting_hosts=$(query 'count_over_time(node_load1[10m]) >= 9' | jq -r .host) &&
    recent_problems=$(query 'last_over_time(ALERTS[10m])' | jq -c 'del(.__name__, .alertstate)' |
      while read -r labels; do directory_for "$labels"; done); then
    for host in $steadily_reporting_hosts; do
      for problem in "$host"/*/; do
        grep -qxF -- "${problem%/}" <<<"$recent_problems" || rm -rf -- "$problem"
      done
    done
  fi
}

session_kept_for_a_day_after_last_use() {
  local host=$1
  mkdir -p "$host"
  if [ -z "$(find "$host" -mindepth 1 \( -type d -o -name session -mmin -1440 \))" ]; then
    new_id ses >"$host/session"
  fi
  cat "$host/session"
}

cd "$STATE_DIRECTORY"
find . \( -name '*.agent-try-*' -o -name '*.try-*' \) -mmin +1440 -delete
if firing=$(curl -fsS --max-time 30 --retry 5 --retry-delay 60 --retry-all-errors "$PROMETHEUS_API/alerts" |
  jq -c '[.data.alerts[] | select(.state == "firing")]'); then
  rm -rf ./*/monitoring-*/
  forget_recovered_problems
else
  firing=$(jq -nc --arg host "$HOST_NAME" --arg message "$MONITORING_DOWN" \
    '[{labels: {alertname: "monitoring", $host}, annotations: {$message}}]')
fi

status=0
for host in $(jq -r '[.[].labels.host] | unique[]' <<<"$firing"); do
  session=$(session_kept_for_a_day_after_last_use "$host")
  open=() messages=() waiting=() title="" problems="" tasks="" left_to_cody=() left_to_cody_notes=""

  while read -r alert; do
    problem=$(directory_for "$(jq -c .labels <<<"$alert")")
    if [ ! -d "$problem" ]; then
      find "$host" \( -path "$problem.left-to-cody" -o -path "$problem.stopped" \) -mmin +1440 -delete
      mkdir "$problem"
    fi
    if handed_to_agent "$problem" && told_cody_today "$problem"; then
      continue
    fi
    if used_up_agent_tries "$problem" && [ -n "$(find "$host" \( -path "$problem.left-to-cody" -o -path "$problem.stopped" \) -mmin -1440)" ]; then
      continue
    fi

    message=$(jq -r .annotations.message <<<"$alert")
    unit=$(jq -r '.labels.name // empty' <<<"$alert")
    if [ -n "$unit" ]; then
      message=${message//UNIT_DESCRIPTION/"$(describe_unit "$host" "$unit")"}
    fi
    if used_up_agent_tries "$problem"; then
      left_to_cody+=("$problem")
      if left_to_cody_marker "$problem"; then
        left_to_cody_notes+="$STILL_BROKEN "
      fi
      left_to_cody_notes+="$(bold_first_sentence "$message")"$'\n'
      continue
    fi
    open+=("$problem")
    messages+=("$message")
    if ! handed_to_agent "$problem"; then
      waiting+=("$problem")
      title=${title:-${message%%. *}}
      problems+="$message"$'\n'
      task=$(jq -r '.annotations.task // empty' <<<"$alert")
      if [ -n "$task" ] && [[ "$tasks" != *"$task"* ]]; then
        tasks+="$task"$'\n'
      fi
    fi
  done < <(jq -c --arg host "$host" '.[] | select(.labels.host == $host)' <<<"$firing")

  outcome="$AGENT_WORKING $(link "$session")"
  if [ "${#waiting[@]}" -gt 0 ]; then
    if hand_over "$session" "$title" /etc/nixos "$problems$tasks"$'\n'"$ESCALATE_PROTOCOL"; then
      touch "$host/session"
      for problem in "${waiting[@]}"; do
        touch "$problem/handed-to-agent" "$problem.agent-try-$(date +%s)"
        rm -f "$problem/told-cody" "$problem/told"
      done
    else
      status=1
      outcome=$NO_AGENT_YET
    fi
  fi

  notes="" due=()
  for i in "${!open[@]}"; do
    problem=${open[i]}
    if told_cody_today "$problem"; then
      continue
    fi
    due+=("$problem")
    if told_cody "$problem"; then
      notes+="$STILL_BROKEN "
    fi
    notes+="$(bold_first_sentence "${messages[i]}")"$'\n'
  done
  if [ -n "$notes" ]; then
    notes+="$outcome"$'\n'
  fi
  if [ -n "$left_to_cody_notes" ]; then
    notes+="${left_to_cody_notes}$NEEDS_CODY $(link "$session")"
  fi
  if [ -n "$notes" ]; then
    if retry inbox "${notes%$'\n'}"; then
      for problem in "${due[@]}"; do touch "$problem/told-cody"; done
      for problem in "${left_to_cody[@]}"; do touch "$problem.left-to-cody" "$host/session"; done
    else
      status=1
    fi
  fi
done
exit "$status"
