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
  own | upstream)
    scope=$1
    flake_update_failed
    ;;
  build | upgrade)
    if [ "$1" = upgrade ] && systemctl is-failed --quiet nightly-build.service; then
      exit 0
    fi
    need=nightly-build
    message="The overnight $1 failed. Check whether a package conflict blocked the build."
    instructions="Start with: journalctl -u nightly-build -u nixos-upgrade --since -12h"
    ;;
  *) exit 1 ;;
esac
escalate "$need" "$message" "$instructions"$'\n'"$RETRY_INSTRUCTIONS"
