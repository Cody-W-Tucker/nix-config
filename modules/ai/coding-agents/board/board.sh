usage() {
  cat >&2 <<'USAGE'
usage:
  board ask [--quiet] [--option <label>]... <title> <<<"<details>"   print the new task's number
  board wait <task>                                                  exit when Cody answers or dismisses it
  board done <task>                                                  close a task that no longer needs Cody
  board asked                                                        print this session's tasks, one JSON object per line
  board post [--reply-to <message>] <channel> <<<"<text>"            print the new message's number
  board listen [--after <cursor>] <channel>                          exit when someone else posts
USAGE
  exit 2
}

die() {
  echo "board: $*" >&2
  exit 1
}

refused=3
only_discord=4

api() {
  local method=$1 path=$2 response code
  shift 2
  response=$(curl -sS --max-time 40 -X "$method" -H 'Content-Type: application/json' \
    --config <(printf 'header = "X-Msgboard-Token: %s"\n' "$(<"$BOARD_TOKEN_FILE")") \
    -w '\n%{http_code}' "$@" "$BOARD_URL/v1$path") || return 1
  code=${response##*$'\n'}
  case $code in
    2*) printf '%s' "${response%$'\n'*}" ;;
    408 | 429 | 5*) return 1 ;;
    *)
      echo "board: $method $path returned $code: ${response%$'\n'*}" >&2
      return "$refused"
      ;;
  esac
}

poll() {
  local status
  while true; do
    status=0
    api GET "$1" || status=$?
    [ "$status" = 1 ] || return "$status"
    sleep 10
  done
}

number() {
  [[ ${1:-} =~ ^[0-9]+$ ]] || usage
}

nonblank() {
  [[ ${1:-} =~ [^[:space:]] ]] || usage
}

channel_record() {
  poll /channels | jq -er --arg name "${1#\#}" \
    'first(.channels[] | select(.name == $name))' || die "no channel named $1"
}

channel_field() {
  local record
  record=$(channel_record "$1")
  jq -er --arg field "$2" '.[$field]' <<<"$record"
}

ask() {
  local quiet="" options=() title details input key task id
  while [[ ${1:-} == --* ]]; do
    case $1 in
      --quiet) quiet=1 ;;
      --option)
        [ $# -ge 2 ] || usage
        nonblank "$2"
        options+=("$2")
        shift
        ;;
      *) usage ;;
    esac
    shift
  done
  [ $# -eq 1 ] || usage
  nonblank "$1"
  title=$1
  [ "${#title}" -le 240 ] || die "the title is over 240 characters; move the rest into the details"
  input=$(cat)
  nonblank "$input"
  details="$input"$'\n\n'"— $from"
  key="$session-${quiet:+quiet-}$(printf '%s\0' "$title" "$details" "${options[@]}" | sha256sum | cut -c1-12)"

  if ! task=$(jq -n --arg title "$title" --arg description "$details" \
    '{$title, $description, notify: false,
      options: [$ARGS.positional | to_entries[] | {id: "option-\(.key)", label: .value}]}' \
    --args -- "${options[@]}" |
    api PUT "/tasks/items/by-key/$key" --retry 3 --retry-connrefused --data-binary @-); then
    [ -z "$quiet" ] || die "the task was not created"
    printf '**%s**\n%s\n' "$title" "$details" | inbox >&2 || die "neither the board nor Discord could be reached"
    echo "board: the task was not created, so there is nothing to wait for; Cody was sent the question in Discord instead" >&2
    exit "$only_discord"
  fi

  id=$(jq -r .id <<<"$task")
  echo "$id"
  if [ -z "$quiet" ] && [ "$(jq -r .state <<<"$task")" = open ]; then
    inbox "**$title**"$'\n'"$BOARD_URL/#tasks/$id" >&2 || die "task $id exists, but the Discord ping failed"
  fi
}

wait_for_answer() {
  local item
  number "${1:-}"
  while item=$(poll "/tasks/items/$1"); do
    if [ "$(jq -r .state <<<"$item")" != open ]; then
      jq -r 'if .closed_reason == "answered" then .answer.body // "Answered, but the message was deleted"
        else "Closed without an answer: \(.closed_reason)" end' <<<"$item"
      return
    fi
    sleep 10
  done
  exit 1
}

asked() {
  api GET "/tasks?archived=true" | jq -c --arg prefix "$session-" '.items[] | select(.key | startswith($prefix)) |
    {id, title, state, closed_reason, quiet: (.key | startswith($prefix + "quiet-")), answer: .answer.body}'
}

close_task() {
  local item
  number "${1:-}"
  item=$(api GET "/tasks/items/$1") || die "could not read task $1"
  [ "$(jq -r .state <<<"$item")" = open ] || return 0
  jq '{action: "done", version, notify: false}' <<<"$item" |
    api POST "/tasks/items/$1/actions" -H "Idempotency-Key: done-$1-$(jq -r .version <<<"$item")" \
      --data-binary @- >/dev/null || die "could not close task $1"
}

post() {
  local reply_to=null channel text input
  if [ "${1:-}" = --reply-to ]; then
    number "${2:-}"
    reply_to=$2
    shift 2
  fi
  [ $# -eq 1 ] || usage
  input=$(cat)
  nonblank "$input"
  channel=$(channel_field "$1" id)
  text="$input"$'\n\n'"— $from"
  jq -n --arg body "$text" --argjson reply_to "$reply_to" '{$body} + if $reply_to then {$reply_to} else {} end' |
    api POST "/channels/$channel/messages" --retry 3 -H "Idempotency-Key: $session-$(date +%s%N)" \
      --data-binary @- | jq -r .id
}

listen() {
  local after="" channel page news record
  if [ "${1:-}" = --after ]; then
    number "${2:-}"
    after=$2
    shift 2
  fi
  [ $# -eq 1 ] || usage
  record=$(channel_record "$1")
  channel=$(jq -r .id <<<"$record")
  [ -n "$after" ] || after=$(jq -r .last_seq <<<"$record")
  while page=$(poll "/channels/$channel/messages?after=$after&wait=25"); do
    after=$(jq -r .next_cursor <<<"$page")
    news=$(jq -r --arg mine "session $session" '.messages[] | select(.body | endswith($mine) | not) |
      "[message \(.id)\(if .thread_id then ", thread \(.thread_id)" else "" end)] " +
      "\(.sender.display_name // .sender.external_id) (\(if .sender.identity_type == "user" then "person" else "agent" end)): \(.body)"' <<<"$page")
    if [ -n "$news" ]; then
      printf '%s\n\nKeep listening with: %sboard listen --after %s %s\n' "$news" "${BOARD_FROM:+BOARD_FROM=$BOARD_FROM }" "$after" "$1"
      return
    fi
  done
  exit 1
}

session=${BOARD_SESSION:-${PI_SESSION_ID:-${OPENCODE_SESSION_ID:-${CLAUDE_CODE_SESSION_ID:-${CODEX_THREAD_ID:-${CODEX_SESSION_ID:-${ANTIGRAVITY_CONVERSATION_ID:-}}}}}}}
[ -n "$session" ] || session="run-$$-$(date +%s%N)"
from="${BOARD_FROM:-agent} on $(uname -n), session $session"

command=${1:-}
[ $# -eq 0 ] || shift
case $command in
  ask) ask "$@" ;;
  wait) wait_for_answer "$@" ;;
  done) close_task "$@" ;;
  asked) asked ;;
  post) post "$@" ;;
  listen) listen "$@" ;;
  *) usage ;;
esac
