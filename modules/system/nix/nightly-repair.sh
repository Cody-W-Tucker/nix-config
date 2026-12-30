upgrade_failed() {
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

  need=upgrade-health
  message="$title. $meaning"
  instructions=$UPGRADE_INSTRUCTIONS
}

flake_update_failed() {
  branch=$(git -C /etc/nixos for-each-ref --sort=-refname --count=1 \
    --format='%(refname:short)' "refs/heads/update/flake-inputs-$scope-*")

  need=nightly-inputs
  message=$UPSTREAM_UPDATE_FAILED
  if [ "$scope" = own ]; then
    message=$OWN_UPDATE_FAILED
  fi

  instructions=${UPDATE_INSTRUCTIONS//UPDATE_SCOPE/"$scope"}
  if [ -n "$branch" ] && [ -d "$HOME/worktrees/codyos/$branch" ]; then
    instructions="The unfinished update is in $HOME/worktrees/codyos/$branch."$'\n'"$instructions"
  fi
}

scope=$1
if [ "$scope" = switch ]; then
  upgrade_failed
else
  flake_update_failed
fi

escalate "$need" "$message" "$instructions"
