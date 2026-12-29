{ pkgs }:

pkgs.writeShellApplication {
  name = "focus-or-run";
  runtimeInputs = [
    pkgs.hyprland
    pkgs.jq
    pkgs.coreutils
    pkgs.gnugrep
    pkgs.systemd
  ];
  text = ''
    # Focus an existing window by class, or launch the application if not found
    # Usage: focus-or-run <window_class> <command_to_run>

    APP_CLASS="$1"
    APP_CMD="$2"
    APP_KEY="''${APP_CLASS%% *}"
    APP_KEY="''${APP_KEY##*/}"
    APP_KEY_LOWER="$(printf '%s' "$APP_KEY" | tr '[:upper:]' '[:lower:]')"

    # A window/tray class may be a reverse-DNS id (ai.opencode.desktop)
    # while rofi passes the binary name (opencode-desktop). Compare
    # alphanumeric tokens, so '.', '-' and '_' are equivalent separators
    # but tokens must still match whole: obs never matches obsidian.
    matches_app_key() {
      local -a needle haystack
      needle=()
      mapfile -t needle < <(printf '%s' "$APP_KEY_LOWER" | tr -cs '[:alnum:]' '\n' | grep -v '^$' || true)
      [ "''${#needle[@]}" -gt 0 ] || return 1
      local field i j matched
      for field in "$@"; do
        haystack=()
        mapfile -t haystack < <(printf '%s' "$field" | tr '[:upper:]' '[:lower:]' | tr -cs '[:alnum:]' '\n' | grep -v '^$' || true)
        for ((i = 0; i + ''${#needle[@]} <= ''${#haystack[@]}; i++)); do
          matched=1
          for ((j = 0; j < ''${#needle[@]}; j++)); do
            [ "''${haystack[i+j]}" = "''${needle[j]}" ] || { matched=0; break; }
          done
          [ "$matched" -eq 1 ] && return 0
        done
      done
      return 1
    }

    activate_tray_item() {
      if ! busctl --user --quiet status org.kde.StatusNotifierWatcher >/dev/null 2>&1; then
        return 1
      fi

      while IFS= read -r item; do
        service="''${item%%/*}"
        path="/''${item#*/}"
        id=$(busctl --user --json=short get-property "$service" "$path" org.kde.StatusNotifierItem Id 2>/dev/null | jq -r '.data // ""' || true)
        title=$(busctl --user --json=short get-property "$service" "$path" org.kde.StatusNotifierItem Title 2>/dev/null | jq -r '.data // ""' || true)
        tooltip=$(busctl --user --json=short get-property "$service" "$path" org.kde.StatusNotifierItem ToolTip 2>/dev/null | jq -r '.data[2] // ""' || true)

        if matches_app_key "$id" "$title" "$tooltip"; then
          busctl --user call "$service" "$path" org.kde.StatusNotifierItem Activate ii 0 0 >/dev/null
          return 0
        fi
      done < <(
        busctl --user --json=short get-property org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems \
          | jq -r '.data[]' \
          || true
      )

      return 1
    }
    WINDOW_ADDRESS=$(hyprctl clients -j | jq -r --arg a "$APP_CLASS" --arg key "$APP_KEY" '
      def toks: ascii_downcase | [splits("[^a-z0-9]+")] | map(select(length > 0));
      def contains_tokens($needle):
        ((. | toks) as $hay
         | ($needle | length > 0)
           and (([""] + $hay + [""]) | join(" ") | contains(" " + ($needle | join(" ")) + " ")));
      first(.[] | select((try (.class | test("^(?:" + $a + ")$"; "i")) catch false) or ((.class // "") | contains_tokens($key | toks))) | .address) // empty')
    if [ -n "$WINDOW_ADDRESS" ]; then
      # Hyprland's Lua config provider rejects the legacy `hyprctl dispatch`
      # IPC syntax, so focus via an executed Lua dispatcher instead.
      hyprctl eval "hl.dispatch(hl.dsp.focus({ window = \"address:$WINDOW_ADDRESS\" }))"
    elif activate_tray_item; then
      :
    else
      $APP_CMD &
    fi
  '';
}
