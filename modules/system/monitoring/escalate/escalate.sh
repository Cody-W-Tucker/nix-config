if [ $# -ne 2 ]; then
  echo "usage: escalate <message> <instructions>" >&2
  exit 2
fi
session=$(new_session)
instructions=$2
title=${1%%. *}
if task=$(board_as "$session" ask --quiet "${title:0:180}" <<<"$1"$'\n\n'"An agent is working on this and closes it once it is fixed."); then
  instructions+=$'\n'"Once it is fixed, run: board done $task"
fi
tell_agent "$session" "$1"$'\n\n'"$instructions"
