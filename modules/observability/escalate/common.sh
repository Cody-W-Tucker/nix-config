retry() {
  local attempt
  for attempt in 1 2 3 4 5; do
    "$@" && return 0
    [ "$attempt" = 5 ] || sleep 30
  done
  return 1
}

link() {
  echo "$OPENCODE_URL/server/$(printf %s "$OPENCODE_URL" | basenc --base64url -w0 | tr -d =)/session/$1"
}

bold_first_sentence() {
  local first=${1%%. *}
  printf '**%s**%s' "$first" "${1#"$first"}"
}

new_id() {
  echo "$1_escalate_$(date +%s%N)"
}

create_session_once() {
  local session=$1 title=$2 directory=$3
  jq -n --arg id "$session" --arg title "$title" --arg directory "$directory" \
    '{$id, $title, location: {$directory}}' |
    xargs -0 opencode-web-api api session.create --data >/dev/null
}

send_prompt_once() {
  local session=$1 message=$2 text=$3
  jq -n --arg id "$message" --arg text "$text" '{$id, $text, resume: true}' |
    xargs -0 opencode-web-api api session.prompt --param "sessionID=$session" --data >/dev/null
}

hand_over() {
  local session=$1 title=$2 directory=$3 prompt=$4 message
  message=$(new_id msg)
  retry create_session_once "$session" "$title" "$directory" &&
    retry send_prompt_once "$session" "$message" "$prompt"
}
