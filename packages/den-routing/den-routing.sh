root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
[[ -f $root/flake.nix && -d $root/modules/hosts ]] || exit 0
base=$(git -C "$root" merge-base HEAD origin/main 2>/dev/null || git -C "$root" rev-parse HEAD)
[[ -n $(git -C "$root" diff "$base" --name-only -- '*.nix' flake.lock) ]] || exit 0

state=${XDG_STATE_HOME:-$HOME/.local/state}/den-routing/$(printf %s "$root" | sha256sum | cut -c1-16)
mkdir -p "$state"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

routing() {
  nix eval --option warn-dirty false --impure --json --expr "import $DEN_ROUTING { flake = \"$1\"; }" 2>/dev/null | jq -r '.[]'
}

before=$state/routing-$base
[[ -s $before ]] || routing "git+file://$root?rev=$base" >"$before" || rm -f "$before"
[[ -s $before ]] || exit 0
routing "$root" >"$work/routing" && [[ -s $work/routing ]] || exit 0

changed=$(diff "$before" "$work/routing" | sed -n -e 's/^< /  - /p' -e 's/^> /  + /p' || true)
if [[ -n $changed ]]; then
  printf 'Den routing changed against %s:\n%s\n' "$(git -C "$root" rev-parse --short "$base")" "$changed"
fi
