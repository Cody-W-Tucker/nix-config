set -euo pipefail

usage() {
  cat <<'EOF'
Usage: codyos-check [--claude] [DIR]

End-of-turn check for a CodyOS checkout. When .nix files differ from the
branch's merge base with origin/main, it reports new .nix files git cannot
see, how Den routing changed, and whether every host still evaluates.

Exit 1 with a report when something is wrong, 0 otherwise. A result is
reported once: the same unchanged failure is not reported again.

  --claude  Read a Claude Code Stop hook event on stdin and answer in its JSON.
EOF
}

format=text
dir=$PWD
while (($#)); do
  case $1 in
  --claude) format=claude ;;
  -h | --help)
    usage
    exit 0
    ;;
  *) dir=$1 ;;
  esac
  shift
done

if [[ $format == claude ]]; then
  event=$(cat)
  cwd=$(jq -r '.cwd // empty' <<<"$event" 2>/dev/null || true)
  dir=${cwd:-$dir}
fi

root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || exit 0
[[ -f $root/flake.nix && -d $root/modules/hosts ]] || exit 0

base=$(git -C "$root" merge-base HEAD origin/main 2>/dev/null || git -C "$root" rev-parse HEAD)
untracked=$(git -C "$root" ls-files --others --exclude-standard -- '*.nix')
changes=$(
  git -C "$root" diff "$base" --binary -- '*.nix' flake.lock
  while IFS= read -r file; do
    if [[ -n $file ]]; then
      printf '%s\n' "$file"
      cat "$root/$file"
    fi
  done <<<"$untracked"
)
[[ -n $changes ]] || exit 0

state=${XDG_STATE_HOME:-$HOME/.local/state}/codyos-check/$(printf %s "$root" | sha256sum | cut -c1-16)
mkdir -p "$state"
fingerprint=$(printf %s "$changes" | sha256sum | cut -c1-64)
if [[ $(cat "$state/passed" 2>/dev/null) == "$fingerprint" || $(cat "$state/reported" 2>/dev/null) == "$fingerprint" ]]; then
  exit 0
fi

indent() {
  sed "s/^/  /"
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
problems=()
notes=()

if [[ -n $untracked ]]; then
  problems+=("New .nix files that git does not track, so the flake cannot see them (run git add):
$(indent <<<"$untracked")")
fi

routing() {
  nix eval --impure --json --option warn-dirty false \
    --expr "import $CODYOS_CHECK_ROUTING { flake = \"$1\"; }" 2>/dev/null
}

rows() {
  jq -r '.hosts | to_entries[] | .key as $host | .value[] | "\($host) \(.aspect) (\(.class))"' "$1" | sort -u
}

base_routing=$state/routing-$base.json
if ! jq -e '.aspectPaths' "$base_routing" >/dev/null 2>&1; then
  routing "git+file://$root?rev=$base" >"$base_routing" || rm -f "$base_routing"
fi

hosts=()
if routing "$root" >"$work/routing.json"; then
  mapfile -t hosts < <(jq -r '.hosts | keys[]' "$work/routing.json")
  if [[ -s $base_routing ]]; then
    added=$(comm -13 <(rows "$base_routing") <(rows "$work/routing.json") | sed 's/^/  + /')
    removed=$(comm -23 <(rows "$base_routing") <(rows "$work/routing.json") | sed 's/^/  - /')
    if [[ -n $added || -n $removed ]]; then
      notes+=("Den routing changed against $(git -C "$root" rev-parse --short "$base"):
$(printf '%s\n%s' "$added" "$removed" | sed '/^$/d')")
    fi
    unreached=$(jq -r --slurpfile base "$base_routing" '
      [.hosts[][] | .aspect] as $reached
      | .aspectPaths - $base[0].aspectPaths - $reached | .[]' "$work/routing.json")
    if [[ -n $unreached ]]; then
      problems+=("New Den aspects that reach no host (include them from their own file, or remove them):
$(indent <<<"$unreached")")
    fi
  fi
else
  notes+=("Den routing could not be read; see the evaluation errors.")
fi
drv() {
  nix eval --raw --option warn-dirty false "$1#nixosConfigurations.$2.config.system.build.toplevel.drvPath"
}

clean() {
  sed -E 's/\x1b\[[0-9;]*m//g' | sed -E "s#/nix/store/[a-z0-9]{32}-source/((modules|packages)/)#\1#g"
}

last_error() {
  awk '
    /^[[:space:]]*error:/ { block = ""; match($0, /^[[:space:]]*/); depth = RLENGTH }
    { line = $0; sub("^ {0," depth "}", "", line); block = block line "\n" }
    END { printf "%s", block }
  '
}

warnings() {
  grep -E '^(evaluation )?warning:' "$1" | grep -v 'Git tree .* is dirty' | sort -u || true
}

if ((${#hosts[@]} == 0)); then
  mapfile -t hosts < <(nix eval --json --option warn-dirty false "$root#nixosConfigurations" \
    --apply builtins.attrNames 2>"$work/flake.err" | jq -r '.[]')
  if ((${#hosts[@]} == 0)); then
    problems+=("The flake does not evaluate:
$(clean <"$work/flake.err" | last_error | sed -n '1,40p' | indent)")
  fi
fi

pids=()
for host in "${hosts[@]}"; do
  drv "$root" "$host" >/dev/null 2>"$work/$host.err" &
  pids+=("$!")
  if [[ ! -e $state/warnings-$base-$host ]]; then
    (drv "git+file://$root?rev=$base" "$host" 2>&1 >/dev/null | clean | warnings /dev/stdin >"$state/warnings-$base-$host") &
  fi
done

for index in "${!hosts[@]}"; do
  host=${hosts[$index]}
  if ! wait "${pids[$index]}"; then
    problems+=("$host does not evaluate:
$(clean <"$work/$host.err" | last_error | sed -n '1,40p' | indent)")
  fi
done
wait || true

for host in "${hosts[@]}"; do
  fresh=$(comm -13 "$state/warnings-$base-$host" <(clean <"$work/$host.err" | warnings /dev/stdin) 2>/dev/null || true)
  if [[ -n $fresh ]]; then
    problems+=("New evaluation warnings on $host:
$(indent <<<"$fresh")")
  fi
done

report=$(
  if ((${#problems[@]})); then
    echo "codyos-check ran at the end of your turn and found problems. Fix them, or explain why they are expected:"
    printf '\n%s\n' "${problems[@]}"
  fi
  if ((${#notes[@]})); then
    printf '\n%s\n' "${notes[@]}"
  fi
)
report=${report#$'\n'}

if ((${#problems[@]})); then
  printf %s "$fingerprint" >"$state/reported"
  if [[ $format == claude ]]; then
    jq -n --arg reason "$report" '{decision: "block", reason: $reason}'
    exit 0
  fi
  printf '%s\n' "$report"
  exit 1
fi

printf %s "$fingerprint" >"$state/passed"
rm -f "$state/reported"
if [[ -n $report ]]; then
  if [[ $format == claude ]]; then
    jq -n --arg message "$report" '{systemMessage: $message}'
  else
    printf '%s\n' "$report"
  fi
fi
