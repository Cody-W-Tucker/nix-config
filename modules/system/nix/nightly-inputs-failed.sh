scope=$1
branch=$(git -C /etc/nixos for-each-ref --sort=-refname --count=1 \
  --format='%(refname:short)' "refs/heads/update/flake-inputs-$scope-*")

case "$scope" in
  own) inputs="your own projects" ;;
  upstream) inputs="upstream packages" ;;
  *) exit 1 ;;
esac

instructions="Start with: journalctl -u nightly-inputs@$scope --since -12h
The next update waits until no update/flake-inputs-$scope-* branch is left.
Fix it through Kata and verify both hosts in the pipeline. Never activate directly.
Once it is merged, build and upgrade right away with: systemctl start --no-block kintsugi-package-conflict-retry"
if [ -n "$branch" ] && [ -d "$HOME/worktrees/codyos/$branch" ]; then
  instructions="The unfinished update is in $HOME/worktrees/codyos/$branch."$'\n'"$instructions"
fi

escalate nightly-inputs \
  "The overnight flake update failed. Updates to $inputs were not merged, so both hosts stay on the versions they had." \
  "$instructions"
