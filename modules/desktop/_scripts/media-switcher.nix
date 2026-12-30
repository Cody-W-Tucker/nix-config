{
  lib,
  pkgs,
  domain,
}:

let
  audiobooks = "audiobooks.${domain}";
  jellyfin = "media.${domain}";
  books = "library/3c19c26d-a72b-4f81-a49e-f361ca3c1b5b";
  podcasts = "library/408d3173-5ea0-4998-9dd0-dcf1fc80c360/latest";

  webApp = "chromium --new-window --app=";
  webClass = host: path: "chrome-${host}__${lib.strings.replaceStrings [ "/" ] [ "_" ] path}-Default";
in
pkgs.writeShellApplication {
  name = "media-switcher";
  runtimeInputs = [
    pkgs.gawk
    pkgs.jq
    pkgs.playerctl
    pkgs.procps
    pkgs.rofi
  ];
  text = ''
    if [[ "''${1:-}" == open ]]; then
      shift
      playerctl --all-players pause 2>/dev/null || true
      exec uwsm-app -- "$@"
    fi

    if pgrep -x rofi >/dev/null; then
      pkill -x rofi
      exit 0
    fi

    ${lib.strings.toShellVars {
      names = [
        "📚 Books"
        "🎙️ Podcasts"
        "🎵 Music"
        "🎬 Movies & TV"
        "📺 YouTube"
      ];
      classes = {
        "📚 Books" = webClass audiobooks books;
        "🎙️ Podcasts" = webClass audiobooks podcasts;
        "🎵 Music" = "feishin";
        "🎬 Movies & TV" = "chrome-${jellyfin}__.*";
        "📺 YouTube" = "chrome-www.youtube.com__.*";
      };
      commands = {
        "📚 Books" = "${webApp}https://${audiobooks}/${books}";
        "🎙️ Podcasts" = "${webApp}https://${audiobooks}/${podcasts}";
        "🎵 Music" = "feishin";
        "🎬 Movies & TV" = "${webApp}https://${jellyfin}";
        "📺 YouTube" = "${webApp}https://www.youtube.com/";
      };
    }}

    history="''${XDG_STATE_HOME:-$HOME/.local/state}/media-switcher/history"
    mkdir -p "$(dirname "$history")"
    touch "$history"

    choice=$(
      printf '%s\n' "''${names[@]}" \
        | awk 'FILENAME != "-" { picks[$0]++; next } { print picks[$0] + 0 "\t" $0 }' "$history" - \
        | sort -s -t $'\t' -k1,1nr \
        | cut -f2- \
        | rofi -dmenu -i -p 'Media' -theme-str 'element-icon { enabled: false; }'
    ) || exit 0
    [[ -n "$choice" ]] || exit 0

    if [[ -n "''${commands[$choice]:-}" ]]; then
      printf '%s\n' "$choice" >>"$history"
      exec focus-or-run "''${classes[$choice]}" "media-switcher open ''${commands[$choice]}"
    fi

    query=$(jq -rn --arg query "$choice" '$query | @uri')
    exec "$0" open ${webApp}"https://www.youtube.com/results?search_query=$query"
  '';
}
