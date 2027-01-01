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

case "$1" in
  own | upstream) scope=$1 ;;
  *) exit 1 ;;
esac
flake_update_failed
escalate "$need" "$message" "$instructions"
