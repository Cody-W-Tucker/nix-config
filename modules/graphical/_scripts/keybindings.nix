{
  lib,
  pkgs,
  binds,
}:

let
  readable =
    lib.replaceStrings
      (
        [
          "mouse:272"
          "mouse:273"
          "mouse:274"
          "XF86"
        ]
        ++ map (n: "code:1${toString n}") (lib.range 0 8)
      )
      (
        [
          "Left mouse"
          "Right mouse"
          "Middle mouse"
          ""
        ]
        ++ map (n: toString (n + 1)) (lib.range 0 8)
      );

  describe =
    bind:
    let
      label = readable (lib.elemAt bind._args 0);
      action = (lib.elemAt bind._args 1).expr;
      options = lib.elemAt bind._args 2;
    in
    {
      row = "${label}${
        lib.fixedWidthString (lib.max 2 (26 - lib.stringLength label)) " " ""
      }${options.description}";
      run =
        if lib.hasPrefix "function" (lib.trim action) then "(${action})()" else "hl.dispatch(${action})";
    };
in
pkgs.writeShellApplication {
  name = "keybindings";
  runtimeInputs = [
    pkgs.hyprland
    pkgs.jq
    pkgs.procps
    pkgs.rofi
  ];
  text = ''
    if [[ "''${1:-}" != --replace ]] && pgrep -x rofi >/dev/null; then
      pkill -x rofi
      exit 0
    fi

    binds=${
      pkgs.writeText "keybindings.json" (
        builtins.toJSON (
          map describe (lib.filter (bind: !((lib.elemAt bind._args 2).mouse or false)) binds)
        )
      )
    }
    choice=$(
      jq -r '.[].row' "$binds" \
        | rofi -dmenu -i -no-custom -replace -p '󰌌' -format i \
          -theme-str 'window { width: 860px; } element-icon { enabled: false; } listview { lines: 12; } entry { placeholder: "Search keybindings"; }'
    ) || exit 0
    hyprctl eval "$(jq -r --argjson i "$choice" '.[$i].run' "$binds")" >/dev/null
  '';
}
