if [ $# -ne 3 ]; then
  echo "usage: escalate <directory> <message> <instructions>" >&2
  exit 2
fi
session=$(new_id ses)
status=0
outcome="$AGENT_WORKING $(link "$session")"
hand_over "$session" "${2%%. *}" "$1" "$2"$'\n\n'"$3" || {
  status=1
  outcome=$NO_AGENT
}
retry inbox "$(bold_first_sentence "$2")"$'\n'"$outcome"
exit "$status"
