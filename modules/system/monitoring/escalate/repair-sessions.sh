collect_replies() {
  local tasks task id reply
  tasks=$(board_as "$1" asked) || return 0
  while read -r task; do
    id=$(jq -r .id <<<"$task")
    if [ -e "$1/seen-$id" ]; then
      continue
    fi
    reply=$(jq -r 'if .closed_reason == "answered" then "Cody answered \"\(.title)\":\n\(.answer // "The answer was deleted. Ask again.")"
      elif .closed_reason == "dismissed" and (.quiet | not) then "Cody dismissed \"\(.title)\" without answering. Do not do what it asked about."
      else empty end' <<<"$task")
    [ -z "$reply" ] || tell_agent "$1" "$reply"
    touch "$1/seen-$id"
  done < <(jq -c 'select(.state == "closed")' <<<"$tasks")

  if [ -z "$(find "$1" \( -name 'prompt-*' -o -mmin -10080 \) -print -quit)" ] &&
    ! jq -e 'select(.state == "open")' <<<"$tasks" >/dev/null; then
    (
      exec 8>>"$1.lock"
      flock 8
      if [ -z "$(find "$1" \( -name 'prompt-*' -o -mmin -10080 \) -print -quit 2>/dev/null)" ]; then
        rm -rf -- "$1"
      fi
    )
  fi
}

add_to_history() {
  printf '**%s**\n\n%s\n' "$2" "${3:0:6000}" |
    BOARD_SESSION=$1 BOARD_FROM=pi timeout 60 board post repairs >/dev/null ||
    echo "repair-sessions: could not post $1's summary to the repairs channel" >&2
}

run_agent() {
  local session=$1 prompts=("$1"/prompt-*) text headline summary task="" status=0
  if [ ! -e "${prompts[0]}" ]; then
    return 0
  fi
  text=$(cat "${prompts[@]}")
  headline=${text%%$'\n'*}
  headline=${headline%%. *}
  if summary=$(cd /etc/nixos && timeout 4h pi -p --session-id "$session" -- "$text" </dev/null); then
    summary=${summary:-Pi finished without a summary.}
  else
    summary="$NO_AGENT Pi stopped with an error."$'\n\n'"$summary"
    task=$(board_as repair-failed ask "$NO_AGENT ${headline:0:180}" <<<"$text"$'\n\n'"Pi stopped with an error at $(date '+%H:%M on %B %-d'). To see why: journalctl -u repair-sessions. Answers here do not start an agent.") || status=$?
  fi
  rm -f "${prompts[@]}"
  echo "$summary"
  add_to_history "$session" "${headline:0:180}" "$summary"
  if [ "$status" != 0 ] && [ "$status" != "$ONLY_DISCORD" ]; then
    if [ -n "$task" ]; then
      echo "repair-sessions: board task $task was created for $session, but Cody was not pinged" >&2
    else
      echo "repair-sessions: no board task could be created for $session's failed repair, and Cody was not pinged" >&2
    fi
    return 1
  fi
}

handle() {
  exec 9>>"$1/lock"
  flock -n 9 || return 0
  collect_replies "$1" 9>&-
  if [ -d "$1" ]; then
    run_agent "$1" 9>&-
  fi
}

cd "$REPAIR_DIR"
until [ "$SECONDS" -ge 3600 ] && [ -z "$(jobs -rp)" ]; do
  for session in ses_escalate_*/; do
    [ -d "$session" ] || continue
    handle "${session%/}" &
  done
  sleep "$POLL_SECONDS"
done
