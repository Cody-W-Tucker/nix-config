set -euo pipefail

beast=${1:?beast copy path is required}
hermes=${2:?hermes export path is required}
state=${STATE_DIRECTORY:?}

if [[ ! -d $beast/home ]]; then
  printf 'No Beast session copy at %s/home yet\n' "$beast" >&2
  exit 1
fi

import_pending() {
  local batches=$1
  local files
  shopt -s nullglob
  files=("$batches"/*.jsonl)
  if ((${#files[@]})); then
    local log="${batches%/batches}/import.log"
    if ! deja sync import "$batches" >"$log" 2>&1; then
      printf 'Déjà Vu import failed; see %s\n' "$log" >&2
      return 1
    fi
    rm -- "${files[@]}" "$log"
  fi
}

ingest() {
  local source=$1 machine=$2 source_home=$3
  shift 3
  local batches="$state/$source/batches"
  local -a isolated=(
    "HOME=$source_home"
    "XDG_CONFIG_HOME=$source_home/.config"
    "XDG_CACHE_HOME=$state/cache"
    "XDG_DATA_HOME=$state/data"
    "DEJA_INDEX_DIR=$state/$source/index"
    "DEJA_NOTES_FILE=$state/no-notes"
    "DEJA_EMBED_OFF=1"
    "DEJA_MACHINE=$machine"
  )
  mkdir -p -- "$batches"
  import_pending "$batches"
  env "${isolated[@]}" "$@" deja index --rebuild
  env "${isolated[@]}" "$@" deja sync export "$batches"
  import_pending "$batches"
}

ingest hermes hermes "$state" DEJA_STORES=hermes "DEJA_HERMES_DB=$hermes"

ingest beast beast "$beast/home" \
  DEJA_STORES=antigravity,claude,codex,copilot-chat,cursor,grok,opencode,pi \
  "DEJA_CURSOR_ROOT=$beast/databases/cursor" \
  "DEJA_OPENCODE_DB=$beast/databases/opencode/opencode.db" \
  "DEJA_OPENCODE_DIFFS=$beast/home/.local/share/opencode/storage/session_diff"

stable="$beast/databases/opencode/opencode-stable.db"
if [[ -f $stable ]]; then
  ingest beast-stable beast "$state" DEJA_STORES=opencode "DEJA_OPENCODE_DB=$stable"
fi
