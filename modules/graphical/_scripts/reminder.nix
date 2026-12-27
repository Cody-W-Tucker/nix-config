{ pkgs }:

pkgs.writeShellApplication {
  name = "reminder";
  runtimeInputs = [
    pkgs.coreutils
    pkgs.jq
    pkgs.libnotify
    pkgs.procps
    pkgs.rofi
    pkgs.systemd
  ];
  text = ''
    if [[ "''${1:-}" != --replace ]] && pgrep -x rofi >/dev/null; then
      pkill -x rofi
      exit 0
    fi

    pending=$(
      systemctl --user list-units --type=timer --output=json 'reminder-*.timer' \
        | jq -r '.[].description | @html'
    )
    help='30 check the oven  ·  2h call back  ·  clear'
    [[ -z "$pending" ]] || help="$pending"$'\n\n'"$help"
    input=$(
      rofi -dmenu -replace -p '󰀠' -mesg "$help" \
        -theme-str 'listview { enabled: false; } message { padding: 14px 24px 20px 24px; } entry { placeholder: "Minutes, then what to remember"; }' \
        </dev/null
    ) || exit 0

    if [[ "$input" == clear ]]; then
      systemctl --user stop 'reminder-*.timer' || true
      notify-send -a Reminder 'Reminders cleared'
      exit 0
    fi

    if [[ ! "$input" =~ ^\ *([0-9]{1,4})\ *(m|h)?(\ +(.*))?$ ]]; then
      notify-send -a Reminder 'No reminder set' 'Start with the minutes, like: 30 check the oven'
      exit 0
    fi
    amount=$((10#''${BASH_REMATCH[1]}))
    unit=minutes
    [[ "''${BASH_REMATCH[2]}" != h ]] || unit=hours
    message="''${BASH_REMATCH[4]:-Time is up}"

    due=$(date -d "+$amount $unit" '+%Y-%m-%d %H:%M:%S')
    at=$(date -d "$due" '+%-I:%M %p')
    systemd_description="''${message//%/%%}"
    systemd_message="''${systemd_description//\$/\$\$}"
    systemd-run --user --quiet --collect --unit="reminder-$(date +%s%N)" \
      --description="$at  $systemd_description" \
      --on-calendar="$due" --timer-property=AccuracySec=1s \
      -- ${pkgs.lib.getExe pkgs.libnotify} -a Reminder -u critical -- Reminder "$systemd_message"
    notify-send -a Reminder -- "Reminder set for $at" "$message"
  '';
}
