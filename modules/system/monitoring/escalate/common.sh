new_session() {
  echo "ses_escalate_$(date +%s%N)"
}

board_as() {
  BOARD_SESSION=$1 BOARD_FROM=escalation board "${@:2}"
}

tell_agent() {
  local session=$REPAIR_DIR/$1 draft
  mkdir -p "$session"
  (
    exec 8>>"$session.lock"
    flock 8
    mkdir -p "$session"
    draft=$(mktemp "$session/draft-XXXXXX")
    printf '%s\n' "$2" >"$draft"
    mv "$draft" "$session/prompt-$(date +%s%N)"
  )
}
