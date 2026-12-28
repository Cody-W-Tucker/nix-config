set -euo pipefail

dest=${AGENT_HISTORY_DEST:?AGENT_HISTORY_DEST is not set}
stage="${XDG_STATE_HOME:-$HOME/.local/state}/agent-history"
umask 077
mkdir -p "$stage"

snapshot() {
  local src=$1 out="$stage/$2" strip=${3:-} table_count
  [ -f "$src" ] || return 0
  if [ -f "$out" ] && [ "$out" -nt "$src" ] && { [ ! -f "$src-wal" ] || [ "$out" -nt "$src-wal" ]; }; then
    return 0
  fi
  mkdir -p "$(dirname "$out")"
  rm -f "$out.in-progress"
  sqlite3 "$src" ".backup '$out.in-progress'"
  if [ "$strip" = "strip-cursor-auth" ]; then
    table_count=$(sqlite3 "$out.in-progress" "SELECT count(*) FROM sqlite_master WHERE type='table' AND name='ItemTable';")
    if [ "$table_count" -gt 0 ]; then
      sqlite3 "$out.in-progress" "DELETE FROM ItemTable WHERE key LIKE 'cursorAuth/%';"
    fi
  fi
  mv -f "$out.in-progress" "$out"
}

snapshot "$HOME/.local/share/opencode/opencode.db" opencode/opencode.db
snapshot "$HOME/.local/share/opencode/opencode-stable.db" opencode/opencode-stable.db

cursor="$HOME/.config/Cursor/User"
snapshot "$cursor/globalStorage/state.vscdb" cursor/globalStorage/state.vscdb strip-cursor-auth
rm -rf "$stage/cursor/workspaceStorage"
for db in "$cursor"/workspaceStorage/*/state.vscdb; do
  [ -f "$db" ] || continue
  snapshot "$db" "cursor/workspaceStorage/$(basename "$(dirname "$db")")/state.vscdb"
done

cd "$HOME"
paths=()
for path in \
  .claude/projects .claude/history.jsonl \
  .codex/sessions .codex/history.jsonl \
  .pi/agent/sessions \
  .grok/sessions \
  .gemini/antigravity-cli/brain .gemini/antigravity-cli/cache .gemini/antigravity-cli/history.jsonl \
  .local/share/opencode/storage \
  .local/share/deja \
  .cursor/projects \
  .config/Code/User/workspaceStorage/*/chatSessions; do
  [ -e "$path" ] && paths+=("$path")
done

if ((${#paths[@]})); then
  rsync -aR --delete --exclude='*.lock' --exclude='session_search.sqlite*' --exclude='.gemini/antigravity-cli/brain/*/scratch' "${paths[@]}" "$dest/home/"
fi
rsync -a --delete "$stage/" "$dest/databases/"
