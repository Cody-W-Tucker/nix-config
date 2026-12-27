upgrade_failed() {
  directory=/etc/nixos
  title=$(cat /run/nixos-upgrade-health/summary || echo "$HEALTH_CHECK_UNFINISHED")

  case "$title" in
    *"was rolled back"* | *"rolling back did not fix it"*)
      meaning=$ROLLED_BACK_MEANING
      detail=$ROLLED_BACK_DETAIL
      ;;
    *"failed before switching"*)
      meaning=$NOT_SWITCHED_MEANING
      detail=$NOT_SWITCHED_DETAIL
      ;;
    *"did not change"*)
      meaning=$UNCHANGED_MEANING
      detail=$UNCHANGED_DETAIL
      ;;
    *)
      meaning=$UNCLEAR_MEANING
      detail=$UNCLEAR_DETAIL
      ;;
  esac

  message="$title. $meaning"
  instructions="$UPGRADE_LOGS"$'\n'"$detail"$'\n'"$UPGRADE_RULES"
}

flake_update_failed() {
  directory=/etc/nixos
  branch=$(git -C /etc/nixos for-each-ref --sort=-refname --count=1 \
    --format='%(refname:short)' "refs/heads/update/flake-inputs-$scope-*")
  if [ -n "$branch" ] && [ -d "$HOME/worktrees/codyos/$branch" ]; then
    directory="$HOME/worktrees/codyos/$branch"
  fi

  message=$UPSTREAM_UPDATE_FAILED
  if [ "$scope" = own ]; then
    message=$OWN_UPDATE_FAILED
  fi

  instructions=${FLAKE_UPDATE_INSTRUCTIONS//UPDATE_SCOPE/"$scope"}
  instructions=${instructions//UPDATE_BRANCH/"${branch:-$NO_UPDATE_BRANCH_CREATED}"}
  instructions=${instructions//SESSION_DIRECTORY/"$directory"}
}

scope=$1
if [ "$scope" = switch ]; then
  upgrade_failed
else
  flake_update_failed
fi

escalate "$directory" "$message" "$instructions"
