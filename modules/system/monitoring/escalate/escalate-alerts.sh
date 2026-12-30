trusted_labels='def trusted_labels:
  (.host // "" | test("\\A[a-z0-9][a-z0-9-]*\\z"))
  and (.alertname // "none" | test("\\A[a-z0-9][a-z0-9-]*\\z"))
  and all(.[]; test("\\A[A-Za-z0-9:_.@/\\\\-]{0,255}\\z"));'

query() {
  curl -fsS --max-time 30 --get --data-urlencode "query=$1" "$PROMETHEUS_API/query" |
    jq -c "$trusted_labels"' .data.result[].metric | select(trusted_labels)'
}

directory_for() {
  jq -r '"\(.host)/\(.alertname)"' <<<"$1" | tr '\n' -
  jq -cS . <<<"$1" | sha256sum | cut -c1-16
}

older_than_a_day() {
  [ -n "$(find "$1" -maxdepth 0 -mmin +1440 2>/dev/null)" ]
}

question_waiting() {
  local tasks open
  tasks=$(board_as "$1" asked) || return 0
  open=$(jq -c 'select(.state == "open" and (.quiet | not))' <<<"$tasks") || return 0
  [ -n "$open" ]
}

describe_unit() {
  local description
  if [ "$1" = "$HOST_NAME" ]; then
    if [ "$3" = user ]; then
      description=$(XDG_RUNTIME_DIR="/run/user/$(id -u)" systemctl --user show --property=Description --value -- "$2") || true
    else
      description=$(systemctl show --property=Description --value -- "$2") || true
    fi
  elif [ "$3" = user ]; then
    description=$(ssh -n -o BatchMode=yes -o ConnectTimeout=5 "$1" \
      "XDG_RUNTIME_DIR=/run/user/\$(id -u) systemctl --user show --property=Description --value -- '$2'") || true
  else
    description=$(ssh -n -o BatchMode=yes -o ConnectTimeout=5 "$1" \
      "systemctl show --property=Description --value -- '$2'") || true
  fi
  echo "${description:-$2}"
}

used_up_agent_tries() {
  [ ! -e "$1/handed-to-agent" ] && { [ -e "$1.left-to-cody" ] ||
    [ "$(find "$host" -path "$1.agent-try-*" -printf . | wc -c)" -ge 3 ]; }
}

close_reminder() {
  if [ -s "$1/told-cody" ]; then
    board_as escalation "done" "$(cat "$1/told-cody")"
  fi
}

close_monitoring_problem() {
  local problem
  problem=$(directory_for "$(jq -nc --arg host "$HOST_NAME" '{alertname: "monitoring", host: $host}')")
  if [ -d "$problem" ] && close_reminder "$problem"; then
    rm -rf -- "$problem"
  fi
}

forget_recovered_problems() {
  local steadily_reporting_hosts recent_problems host problem
  if steadily_reporting_hosts=$(query 'count_over_time(node_load1[10m]) >= 9' | jq -r .host) &&
    recent_problems=$(query 'last_over_time(ALERTS[10m])' | jq -c 'del(.__name__, .alertstate)' |
      while read -r labels; do directory_for "$labels"; done); then
    for host in $steadily_reporting_hosts; do
      for problem in "$host"/*/; do
        if ! grep -qxF -- "${problem%/}" <<<"$recent_problems" &&
          close_reminder "$problem"; then
          rm -rf -- "$problem"
        fi
      done
    done
  fi
}

session_kept_for_a_day_after_last_use() {
  local host=$1
  mkdir -p "$host"
  if [ -z "$(find "$host" -mindepth 1 \( -type d -o -name session -mmin -1440 \))" ]; then
    new_session >"$host/session"
  fi
  cat "$host/session"
}

cd "$STATE_DIRECTORY"
find . -name '*.agent-try-*' -mmin +1440 -delete
if firing=$(curl -fsS --max-time 30 --retry 5 --retry-delay 60 --retry-all-errors "$PROMETHEUS_API/alerts" |
  jq -c "$trusted_labels"' [.data.alerts[] | select(.state == "firing" and (.labels | trusted_labels))]'); then
  close_monitoring_problem
  forget_recovered_problems
else
  firing=$(jq -nc --arg host "$HOST_NAME" --arg message "$MONITORING_DOWN" \
    '[{labels: {alertname: "monitoring", $host}, annotations: {$message}}]')
fi

status=0
for host in $(jq -r '[.[].labels.host] | unique[]' <<<"$firing"); do
  session=$(session_kept_for_a_day_after_last_use "$host")
  waiting=() problems="" tasks=""

  while read -r alert; do
    problem=$(directory_for "$(jq -c .labels <<<"$alert")")
    if [ ! -d "$problem" ]; then
      if older_than_a_day "$problem.left-to-cody" &&
        { [ ! -s "$problem.left-to-cody" ] || board_as escalation "done" "$(cat "$problem.left-to-cody")"; }; then
        rm -f -- "$problem.left-to-cody"
      fi
      mkdir "$problem"
    fi
    if [ -e "$problem/handed-to-agent" ]; then
      if ! older_than_a_day "$problem/handed-to-agent" ||
        { [ -e "$problem/told-cody" ] && ! older_than_a_day "$problem/told-cody"; } ||
        question_waiting "$session"; then
        continue
      fi
      record=$problem/told-cody
      headline=$STILL_BROKEN
    elif used_up_agent_tries "$problem"; then
      record=$problem.left-to-cody
      if { [ -e "$record" ] && ! older_than_a_day "$record"; } ||
        question_waiting "$session"; then
        continue
      fi
      headline=$NEEDS_CODY
    else
      record=""
    fi

    message=$(jq -r .annotations.message <<<"$alert")
    unit=$(jq -r '.labels.name // empty' <<<"$alert")
    scope=$(jq -r '.labels.scope // empty' <<<"$alert")
    if [ -n "$unit" ]; then
      message=${message//UNIT_DESCRIPTION/"$(describe_unit "$host" "$unit" "$scope")"}
    fi

    if [ -n "$record" ]; then
      sent=0
      title="$headline ${message%%. *}"
      reminder=$(board_as "$session" ask "${title:0:180}" <<<"$message Checked on $(date '+%B %-d'). $ANSWER_GOES_TO_AGENT") || sent=$?
      if [ -n "$reminder" ]; then
        echo "$reminder" >"$record"
        touch "$host/session"
      elif [ "$sent" = 0 ] || [ "$sent" = "$ONLY_DISCORD" ]; then
        touch "$record" "$host/session"
      fi
      if [ "$sent" != 0 ] && [ "$sent" != "$ONLY_DISCORD" ]; then
        status=1
      fi
      continue
    fi

    waiting+=("$problem")
    problems+="$message"$'\n'
    task=$(jq -r '.annotations.task // empty' <<<"$alert")
    if [ -n "$task" ] && [[ "$tasks" != *"$task"* ]]; then
      tasks+="$task"$'\n'
    fi
  done < <(jq -c --arg host "$host" '.[] | select(.labels.host == $host)' <<<"$firing")

  if [ "${#waiting[@]}" -gt 0 ]; then
    tell_agent "$session" "$problems$tasks"$'\n'"$ESCALATE_PROTOCOL"
    touch "$host/session"
    for problem in "${waiting[@]}"; do
      touch "$problem/handed-to-agent" "$problem.agent-try-$(date +%s)"
    done
  fi
done
exit "$status"
