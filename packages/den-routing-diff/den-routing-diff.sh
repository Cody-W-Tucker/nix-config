set -euo pipefail

[[ ${KIWARI_TURN_NIX_CHANGED-} != 0 ]] || exit 0

root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
[[ -f $root/flake.nix && -d $root/modules/hosts ]] || exit 0

state=${XDG_STATE_HOME:-$HOME/.local/state}/den-routing-diff/$(printf %s "$root" | sha256sum | cut -c1-16)
mkdir -p "$state"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

routing() {
  DEN_ROUTING_FLAKE=$1 nix eval --option warn-dirty false --impure --json \
    --expr "import $DEN_ROUTING { flake = builtins.getEnv \"DEN_ROUTING_FLAKE\"; }" |
    jq -r '.[]'
}

routing "$root" >"$work/routing" || {
  echo "den-routing-diff: cannot evaluate current routing" >&2
  exit 1
}

before=$state/routing
changed=
if [[ -f $before ]]; then
  diff_rc=0
  diff "$before" "$work/routing" >"$work/diff" || diff_rc=$?
  if [[ $diff_rc -gt 1 ]]; then
    echo "den-routing-diff: cannot diff routing snapshots" >&2
    exit 1
  fi
  if [[ $diff_rc -eq 1 ]]; then
    changed=$(
      awk '
        /^[<>] / {
          sign = ($1 == "<") ? "-" : "+"
          host = $2
          sub(/^[<>] [^ ]+ /, "")
          entries[host] = entries[host] sprintf("    %s %s\n", sign, $0)
        }
        END {
          PROCINFO["sorted_in"] = "@ind_str_asc"
          for (host in entries) {
            printf "  %s:\n%s", host, entries[host]
          }
        }
      ' "$work/diff"
    )
  fi
fi
cp "$work/routing" "$before"
if [[ -n $changed ]]; then
  printf 'Den routing changed since the last turn check:\n%s\nTrace unexpected routes with the den-trace skill (.agents/skills/den-trace/SKILL.md).\n' "$changed"
fi
