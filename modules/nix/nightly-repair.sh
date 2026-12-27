upgrade_failed() {
  directory=/etc/nixos
  title=$(cat /run/nixos-upgrade-health/summary || echo "$HEALTH_CHECK_UNFINISHED")

  case "$title" in
    *"was rolled back"* | *"rolling back did not fix it"*)
      meaning=$ROLLED_BACK_MEANING
      ;;
    *"failed before switching"*)
      meaning=$NOT_SWITCHED_MEANING
      ;;
    *"did not change"*)
      meaning=$UNCHANGED_MEANING
      ;;
    *)
      meaning=$UNCLEAR_MEANING
      ;;
  esac

  message="$title. $meaning"
  instructions=$UPGRADE_INSTRUCTIONS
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

  instructions=${UPDATE_INSTRUCTIONS//UPDATE_SCOPE/"$scope"}
}

scope=$1
if [ "$scope" = switch ]; then
  upgrade_failed
else
  flake_update_failed
fi

escalate "$directory" "$message" "$instructions"
