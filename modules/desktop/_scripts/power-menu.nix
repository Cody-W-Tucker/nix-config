{ pkgs }:

pkgs.writeShellApplication {
  name = "power-menu";
  runtimeInputs = [
    pkgs.procps
    pkgs.rofi
    pkgs.systemd
    pkgs.uwsm
  ];
  text = ''
    if [[ "''${1:-}" != --replace ]] && pgrep -x rofi >/dev/null; then
      pkill -x rofi
      exit 0
    fi

    tile() {
      printf "<span size='280%%'>%b</span>\n<span size='90%%'>%s</span>" "$1" "$2"
    }

    choice=$(
      {
        tile '\U000F033E' Lock
        printf '|'
        tile '\U000F0594' Suspend
        printf '|'
        tile '\U000F0343' 'Log out'
        printf '|'
        tile '\U000F0709' Reboot
        printf '|'
        tile '\U000F0425' 'Shut down'
      } | rofi -dmenu -i -no-custom -replace -theme power \
        -markup-rows -sep '|' -eh 4 -format i \
        -kb-move-char-back "" -kb-move-char-forward "" \
        -kb-row-left Left -kb-row-right Right
    ) || exit 0

    case "$choice" in
      0) loginctl lock-session ;;
      1) systemctl suspend ;;
      2) uwsm stop ;;
      3) systemctl reboot ;;
      4) systemctl poweroff ;;
    esac
  '';
}
