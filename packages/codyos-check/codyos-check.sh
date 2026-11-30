set -euo pipefail

usage() {
  cat <<'EOF'
Usage: codyos-check [--hook=claude|antigravity] [DIR]

End-of-turn check for a CodyOS checkout. When .nix files differ from the
merge base with origin/main, it reports lint/rules hits in the changed files,
.nix files git cannot see, and any host that no longer evaluates or has new
evaluation warnings, and notes how Den routing changed. Each unchanged state
is checked once. It does nothing inside a no-mistakes pipeline run.

Exit 1 with a report when something is wrong, 0 otherwise.

  --hook=claude       Answer as a Claude Code or Codex Stop hook.
  --hook=antigravity  Read an Antigravity Stop event on stdin and answer it.
EOF
}

problems=()
notes=()

indent() {
  sed 's/^/  /'
}

problem() {
  problems+=("$1"$'\n'"$(indent <<<"$2")")
}

note() {
  notes+=("$1"$'\n'"$(indent <<<"$2")")
}

clean() {
  sed -E -e 's/\x1b\[[0-9;]*m//g' -e "s#/nix/store/[a-z0-9]{32}-source/((modules|packages)/)#\1#g"
}

last_error() {
  awk '
    /^[[:space:]]*error:/ { block = ""; match($0, /^[[:space:]]*/); depth = RLENGTH }
    { line = $0; sub("^ {0," depth "}", "", line); block = block line "\n" }
    END { printf "%s", block }
  ' | sed -n '1,40p'
}

warnings() {
  grep -E '^(evaluation )?warning:' | grep -v 'Git tree .* is dirty' | sort -u || true
}

nix_eval() {
  nix eval --option warn-dirty false "$@"
}

evaluate_host() {
  nix_eval --raw "$1#nixosConfigurations.$2.config.system.build.toplevel.drvPath" >/dev/null
}

routing() {
  nix_eval --impure --json --expr "import $CODYOS_CHECK_ROUTING { flake = \"$1\"; }" 2>/dev/null | jq -r '.[]'
}

check_lint() {
  local files hits
  mapfile -t files < <(
    {
      git -C "$root" diff "$base" --name-only --diff-filter=d -- '*.nix'
      printf '%s\n' "$untracked"
    } | sed '/^$/d' | sort -u
  )
  ((${#files[@]})) || return 0
  if ! hits=$(cd "$root" && ast-grep scan --color never --report-style short "${files[@]}" 2>/dev/null); then
    problem "lint/rules flag these lines; each message says what to write instead:" "$(grep -E '^[^ ]+:[0-9]+:[0-9]+: ' <<<"$hits")"
  fi
}

check_untracked() {
  if [[ -n $untracked ]]; then
    problem "New .nix files that git does not track, so the flake cannot see them (run git add):" "$untracked"
  fi
}

check_routing() {
  local before=$state/routing-$base
  [[ -s $before ]] || routing "$baseref" >"$before" || rm -f "$before"
  if [[ -s $before ]] && routing "$root" >"$work/routing" && [[ -s $work/routing ]]; then
    local changed
    changed=$(diff "$before" "$work/routing" | sed -n -e 's/^< /- /p' -e 's/^> /+ /p' || true)
    if [[ -n $changed ]]; then
      note "Den routing changed against $(git -C "$root" rev-parse --short "$base"):" "$changed"
    fi
  fi
}

check_hosts() {
  local hosts host fresh baseline
  if ! hosts=$(nix_eval --json "$root#nixosConfigurations" --apply builtins.attrNames 2>"$work/flake.err" | jq -r '.[]'); then
    problem "The flake does not evaluate:" "$(clean <"$work/flake.err" | last_error)"
    return
  fi

  for host in $hosts; do
    { evaluate_host "$root" "$host" 2>"$work/$host.err" || touch "$work/$host.failed"; } &
    if [[ ! -s $state/warnings-$base-$host ]]; then
      { evaluate_host "$baseref" "$host" 2>&1 | clean | warnings >"$state/warnings-$base-$host" || rm -f "$state/warnings-$base-$host"; } &
    fi
  done
  wait

  for host in $hosts; do
    if [[ -e $work/$host.failed ]]; then
      problem "$host does not evaluate:" "$(clean <"$work/$host.err" | last_error)"
    fi
    baseline=$state/warnings-$base-$host
    [[ -e $baseline ]] || baseline=/dev/null
    fresh=$(comm -13 "$baseline" <(clean <"$work/$host.err" | warnings))
    if [[ -n $fresh ]]; then
      problem "New evaluation warnings on $host:" "$fresh"
    fi
  done
}

respond() {
  local report
  report=$(
    if ((${#problems[@]})); then
      echo "codyos-check ran at the end of your turn and found problems. Fix them, or explain why they are expected:"
    fi
    printf '\n%s\n' "${problems[@]}" "${notes[@]}"
  )
  report=${report#$'\n'}
  [[ -n ${report//[[:space:]]/} ]] || return 0

  if ((${#problems[@]})); then
    case $format in
    claude) jq -n --arg reason "$report" '{decision: "block", reason: $reason}' ;;
    antigravity) jq -n --arg reason "$report" '{decision: "continue", reason: $reason}' ;;
    *)
      printf '%s\n' "$report"
      return 1
      ;;
    esac
    return 0
  fi
  case $format in
  claude) jq -n --arg message "$report" '{systemMessage: $message}' ;;
  antigravity) ;;
  *) printf '%s\n' "$report" ;;
  esac
}

[[ -z ${NO_MISTAKES_GATE:-} ]] || exit 0

format=text
dir=$PWD
for arg; do
  case $arg in
  --hook=claude | --hook=antigravity) format=${arg#--hook=} ;;
  -h | --help)
    usage
    exit 0
    ;;
  *) dir=$arg ;;
  esac
done

if [[ $format == antigravity ]]; then
  event=$(cat)
  [[ $(jq -r '.terminationReason // ""' <<<"$event") == model_stop ]] || exit 0
  dir=$(jq -r --arg dir "$dir" '.workspacePaths[0] // $dir' <<<"$event")
fi

root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || exit 0
[[ -f $root/flake.nix && -d $root/modules/hosts ]] || exit 0
base=$(git -C "$root" merge-base HEAD origin/main 2>/dev/null || git -C "$root" rev-parse HEAD)
baseref="git+file://$root?rev=$base"
untracked=$(git -C "$root" ls-files --others --exclude-standard -- '*.nix')

fingerprint=$(
  {
    git -C "$root" diff "$base" -- '*.nix' flake.lock
    for file in $untracked; do cat "$root/$file"; done
  } | sha256sum | cut -c1-64
)
[[ -n $(git -C "$root" diff "$base" --name-only -- '*.nix' flake.lock)$untracked ]] || exit 0

state=${XDG_STATE_HOME:-$HOME/.local/state}/codyos-check/$(printf %s "$root" | sha256sum | cut -c1-16)
mkdir -p "$state"
[[ $(cat "$state/last" 2>/dev/null) != "$fingerprint" ]] || exit 0

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

check_lint
check_untracked
check_routing
check_hosts
status=0
respond || status=$?
printf %s "$fingerprint" >"$state/last"
exit $status
