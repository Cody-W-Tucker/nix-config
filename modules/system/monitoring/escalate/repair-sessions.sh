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
    rm -rf -- "$1"
  fi
}

run_agent() {
  local session=$1 prompts=("$1"/prompt-*) text headline
  if [ ! -e "${prompts[0]}" ]; then
    return 0
  fi
  text=$(cat "${prompts[@]}")
  headline=${text%%$'\n'*}
  headline=${headline%%. *}
  if ! (cd /etc/nixos && timeout 4h pi -p --session-id "$session" -- "$text" </dev/null); then
    board_as repair-failed ask "$NO_AGENT ${headline:0:180}" <<<"$text"$'\n\n'"Pi stopped with an error at $(date '+%H:%M on %B %-d'). To see why: journalctl -u repair-sessions. Answers here do not start an agent." || true
  fi
  rm -f "${prompts[@]}"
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
