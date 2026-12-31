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
  mkdir -p "$(dirname "$out")" || return 1
  rm -f "$out.in-progress" || return 1
  sqlite3 "$src" ".backup '$out.in-progress'" || return 1
  if [ "$strip" = "strip-cursor-auth" ]; then
    table_count=$(sqlite3 "$out.in-progress" "SELECT count(*) FROM sqlite_master WHERE type='table' AND name='ItemTable';") || return 1
    if [ "$table_count" -gt 0 ]; then
      sqlite3 "$out.in-progress" "DELETE FROM ItemTable WHERE key LIKE 'cursorAuth/%';" || return 1
    fi
  fi
  mv -f "$out.in-progress" "$out" || return 1
}

push_once() {
  local ssh_opts="ssh -o ConnectTimeout=10 -o ServerAliveInterval=15 -o ServerAliveCountMax=3" started
  started=$(date +%s)

  snapshot "$HOME/.local/share/opencode/opencode.db" opencode/opencode.db || return 1
  snapshot "$HOME/.local/share/opencode/opencode-stable.db" opencode/opencode-stable.db || return 1

  local cursor="$HOME/.config/Cursor/User"
  snapshot "$cursor/globalStorage/state.vscdb" cursor/globalStorage/state.vscdb strip-cursor-auth || return 1
  rm -rf "$stage/cursor/workspaceStorage" || return 1
  for db in "$cursor"/workspaceStorage/*/state.vscdb; do
    [ -f "$db" ] || continue
    snapshot "$db" "cursor/workspaceStorage/$(basename "$(dirname "$db")")/state.vscdb" || return 1
  done

  cd "$HOME" || return 1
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
    rsync -aR --delete --timeout=60 -e "$ssh_opts" --exclude='*.lock' --exclude='session_search.sqlite*' --exclude='.gemini/antigravity-cli/brain/*/scratch' "${paths[@]}" "$dest/home/" || return 1
  fi
  rsync -a --delete --timeout=60 -e "$ssh_opts" "$stage/" "$dest/databases/" || return 1
  echo "$started" >"$stage/copied-through" || return 1
  rsync -a --timeout=60 -e "$ssh_opts" "$stage/copied-through" "$dest/databases/" || return 1
}

deadline=$(($(date +%s) + 3600))
while :; do
  now=$(date +%s)
  if ((now >= deadline)); then
    exit 1
  fi
  status=0
  push_once || status=$?
  if ((status == 0)); then
    exit 0
  fi
  now=$(date +%s)
  remaining=$((deadline - now))
  if ((remaining <= 0)); then
    exit 1
  fi
  if ((remaining < 60)); then
    sleep "$remaining"
  else
    sleep 60
  fi
done
