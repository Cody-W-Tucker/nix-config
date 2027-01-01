{
  den.aspects.desktop = {
    provides.to-users.homeManager =
      {
        config,
        osConfig,
        pkgs,
        ...
      }:
      let
        inherit (config.lib.stylix) colors;
      in
      {
        home.packages = [
          (pkgs.callPackage ./_launcher-scripts/clipboard-history.nix { })
          (pkgs.callPackage ./_launcher-scripts/focus-or-run.nix { })
          (pkgs.callPackage ./_launcher-scripts/keybindings.nix {
            binds = config.wayland.windowManager.hyprland.settings.bind;
          })
          (pkgs.callPackage ./_launcher-scripts/media-switcher.nix { inherit (osConfig.codyos.site) domain; })
          (pkgs.callPackage ./_launcher-scripts/power-menu.nix { })
          (pkgs.callPackage ./_launcher-scripts/reminder.nix { })
          (pkgs.callPackage ./_launcher-scripts/rofi-launcher.nix { })
        ];

        programs.rofi = {
          enable = true;
          plugins = [ pkgs.rofi-calc ];
          settings = {
            modi = "drun";
            show-icons = true;
            icon-theme = "Adwaita";
            font = "${config.stylix.fonts.monospace.name} 16";
            drun-display-format = "{name}";
            display-drun = "󰍉";
            display-calc = "󰃬";
            drun.gio-launch = false;
          };
          theme = "spotlight";
        };

        xdg.configFile = {
          "rofi/colors.rasi".text = ''
            * {
              foreground: #${colors.base05};
              muted: #${colors.base05}99;
              panel: #${colors.base00}f2;
              glass: #${colors.base00}d9;
              raised: #${colors.base01};
              card: #${colors.base01}66;
              blue: #${colors.base0D};
              teal: #${colors.base0C};
            }
          '';
          "rofi/base.rasi".source = ./_rofi/base.rasi;
          "rofi/spotlight.rasi".source = ./_rofi/spotlight.rasi;
          "rofi/clipboard.rasi".source = ./_rofi/clipboard.rasi;
          "rofi/power.rasi".source = ./_rofi/power.rasi;
        };

        xdg.desktopEntries =
          let
            blueIcon =
              icon:
              pkgs.runCommand "${icon}.svg" { } ''
                sed -E 's/fill="#[0-9a-f]{6}"/fill="#${colors.base0D}"/g' \
                  ${pkgs.adwaita-icon-theme}/share/icons/Adwaita/symbolic/*/${icon}-symbolic.svg > $out
              '';
            action = name: exec: icon: keywords: {
              inherit name;
              exec = "${exec} --replace";
              icon = "${blueIcon icon}";
              settings.Keywords = keywords;
            };
            hidden = name: {
              inherit name;
              noDisplay = true;
            };
          in
          {
            clipboard-history = action "Clipboard history" "clipboard-history" "edit-paste" "copy;paste;";
            keybindings = action "Keybindings" "keybindings" "input-keyboard" "shortcuts;keys;";
            power-menu =
              action "Power" "power-menu" "system-shutdown"
                "lock;suspend;sleep;log out;reboot;restart;shut down;";
            reminder = action "Reminder" "reminder" "alarm" "timer;alarm;";

            kvantummanager = hidden "Kvantum Manager";
            "org.kde.kdeconnect.nonplasma" = hidden "KDE Connect Indicator";
            qt5ct = hidden "Qt5 Settings";
            qt6ct = hidden "Qt6 Settings";
            rofi = hidden "Rofi";
            rofi-theme-selector = hidden "Rofi Theme Selector";
          };
      };
  };
}
