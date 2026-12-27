{ pkgs }:

pkgs.writeShellApplication {
  name = "clipboard-history";
  runtimeInputs = [
    pkgs.cliphist
    pkgs.coreutils
    pkgs.gawk
    pkgs.hyprland
    pkgs.procps
    pkgs.rofi
    pkgs.wl-clipboard
  ];
  text = ''
    if [[ "''${1:-}" != --replace ]] && pgrep -x rofi >/dev/null; then
      pkill -x rofi
      exit 0
    fi

    images="$XDG_RUNTIME_DIR/clipboard-history"
    mkdir -p "$images"

    paste_into_window() {
      sleep 0.2
      hyprctl eval '
        local window = hl.get_active_window()
        local mods = window and window.class == "kitty" and "CTRL SHIFT" or "CTRL"
        hl.dispatch(hl.dsp.send_shortcut({ mods = mods, key = "V" }))
      ' >/dev/null
    }

    row=0
    while true; do
      mapfile -t entries < <(cliphist -preview-width 1000 list)
      (( ''${#entries[@]} > 0 )) || exit 0

      declare -A current=()
      for entry in "''${entries[@]}"; do
        if [[ "$entry" =~ ^([0-9]+)$'\t'"[[ binary data ".*" "(png|jpg|jpeg|bmp|gif|webp)" " ]]; then
          image="$images/''${BASH_REMATCH[1]}.''${BASH_REMATCH[2]}"
          current["$image"]=1
          [[ -s "$image" ]] || cliphist decode <<<"$entry" >"$image"
        fi
      done
      for image in "$images"/*; do
        [[ -n "''${current[$image]:-}" ]] || rm -f "$image"
      done

      status=0
      choice=$(
        printf '%s\n' "''${entries[@]}" \
          | gawk -v images="$images" '
              function wrap(text, width, lines,    out, cut, n) {
                while (length(text) > width) {
                  if (++n == lines) return out substr(text, 1, width - 1) "…"
                  cut = width
                  while (cut > width / 2 && substr(text, cut, 1) != " ") cut--
                  if (cut <= width / 2) cut = width
                  out = out substr(text, 1, cut) "\n"
                  text = substr(text, cut + 1)
                }
                return out text
              }
              {
                id = $0
                sub(/\t.*/, "", id)
                text = substr($0, length(id) + 2)
                if (match(text, /^\[\[ binary data (.*) (png|jpg|jpeg|bmp|gif|webp) ([0-9]+)x([0-9]+) \]\]$/, image))
                  printf "Image · %s×%s · %s%cicon\x1f%s/%s.%s\x1e", image[3], image[4], image[1], 0, images, id, image[2]
                else
                  printf "%s%cdisplay\x1f%s\x1e", text, 0, wrap(text, 38, 18)
              }' \
          | rofi -dmenu -i -no-custom -replace -show-icons -theme clipboard \
            -p '󰅌' -sep '\x1e' -eh 2 -format i -selected-row "$row" \
            -mesg 'Enter copy  ·  Shift+Enter paste  ·  Shift+Delete remove' \
            -kb-accept-alt "" -kb-custom-1 Shift+Return \
            -kb-delete-entry "" -kb-custom-2 Shift+Delete
      ) || status=$?
      [[ -n "$choice" && "$choice" -ge 0 ]] || exit 0
      entry="''${entries[$choice]}"

      case "$status" in
        0 | 10)
          cliphist decode <<<"$entry" | wl-copy
          if ((status == 10)); then paste_into_window; fi
          exit 0
          ;;
        11)
          cliphist delete <<<"$entry"
          row=$choice
          ;;
        *) exit 0 ;;
      esac
    done
  '';
}
