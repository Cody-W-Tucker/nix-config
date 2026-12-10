set -euo pipefail

root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
[[ -f $root/flake.nix && -d $root/modules/hosts ]] || exit 0

state=${XDG_STATE_HOME:-$HOME/.local/state}/den-routing/$(printf %s "$root" | sha256sum | cut -c1-16)
mkdir -p "$state"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

routing() {
  nix eval --option warn-dirty false --impure --json --expr "import $DEN_ROUTING { flake = \"$1\"; }" | jq -r '.[]'
}

routing "$root" >"$work/routing" || {
  echo "den-routing: cannot evaluate current routing" >&2
  exit 1
}

before=$state/routing
changed=
if [[ -f $before ]]; then
  changed=$(diff "$before" "$work/routing" | sed -n -e 's/^< /  - /p' -e 's/^> /  + /p' || true)
fi
cp "$work/routing" "$before"
if [[ -n $changed ]]; then
  printf 'Den routing changed since the last turn check:\n%s\n' "$changed"
fi
