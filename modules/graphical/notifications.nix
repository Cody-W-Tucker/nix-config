{
  den.aspects.graphical = {
    provides.to-users.homeManager =
      { config, ... }:
      let
        rounding = toString config.wayland.windowManager.hyprland.settings.config.decoration.rounding;
        frame = edge: ''
          border: 2px solid transparent;
          border-radius: ${rounding}px;
          box-shadow: none;
          background-color: transparent;
          background-image: linear-gradient(@base00, @base00), ${edge};
          background-origin: border-box;
          background-clip: padding-box, border-box;
        '';
        activeBorder = "linear-gradient(45deg, @base0C, @base0D, @base0B, @base0E)";
        card = ".notification-row .notification-background .notification";
        content = "${card} .notification-default-action .notification-content";
      in
      {
        services.swaync = {
          enable = true;
          style = ''
            :root {
              --border-radius: ${rounding}px;
              --notification-icon-size: 40px;
              --notification-group-icon-size: 24px;
            }

            ${card}.low { ${frame "linear-gradient(@base02, @base02)"} }
            ${card}.normal { ${frame activeBorder} }
            ${card}.critical { ${frame "linear-gradient(@base08, @base08)"} }

            .notification-group.collapsed ${card}.low { ${frame "linear-gradient(@base02, @base02)"} }
            .notification-group.collapsed ${card}.normal { ${frame activeBorder} }
            .notification-group.collapsed ${card}.critical { ${frame "linear-gradient(@base08, @base08)"} }
            .notification-group.collapsed .notification-row:not(:last-child) .notification-background .notification {
              opacity: 0.55;
            }

            ${card} .notification-default-action {
              padding: 8px 6px;
            }
            ${card} .notification-default-action:hover {
              background: alpha(@base05, 0.05);
            }
            ${content} {
              border: none;
              background: transparent;
            }
            ${content} .image {
              border-radius: 8px;
              margin: 4px 8px 4px 4px;
            }
            ${content} .text-box .summary {
              color: @base05;
              font-weight: bold;
              font-size: 1.1em;
            }
            ${content} .text-box .body {
              color: alpha(@base05, 0.75);
              font-size: 1em;
            }
            ${content} .text-box .time {
              color: alpha(@base05, 0.5);
              font-weight: normal;
              font-size: 0.9em;
              margin-right: 6px;
              transition: opacity 150ms ease-out;
            }
            .notification-row:hover ${content} .text-box .time {
              opacity: 0;
            }

            .notification-row .close-button {
              opacity: 0;
              color: alpha(@base05, 0.8);
              background: transparent;
              transition: opacity 150ms ease-out;
            }
            .notification-row:hover .close-button {
              opacity: 1;
            }
            .notification-row .close-button:hover {
              color: @base05;
              background: alpha(@base05, 0.12);
            }

            ${card} .notification-alt-actions {
              padding: 0;
              background: none;
              border-top: 1px solid alpha(@base05, 0.12);
            }
            ${card} .notification-alt-actions .notification-action {
              margin: 0;
              padding: 0;
              background: transparent;
            }
            ${card} .notification-alt-actions .notification-action + .notification-action {
              border-left: 1px solid alpha(@base05, 0.12);
            }
            ${card} .notification-alt-actions .notification-action > button {
              min-height: 32px;
              border: none;
              border-radius: 0;
              box-shadow: none;
              background: transparent;
              color: @base05;
            }
            ${card} .notification-alt-actions .notification-action > button:hover {
              background: alpha(@base05, 0.08);
            }
            ${card} .notification-alt-actions .notification-action:first-child > button {
              border-bottom-left-radius: ${rounding}px;
            }
            ${card} .notification-alt-actions .notification-action:last-child > button {
              border-bottom-right-radius: ${rounding}px;
            }

            ${content} .inline-reply {
              margin-top: 8px;
              margin-bottom: 4px;
            }
            ${content} .inline-reply .inline-reply-entry {
              border: none;
              border-radius: 6px;
              padding: 8px;
              background: @base01;
            }
            ${content} .inline-reply .inline-reply-button {
              border: none;
              border-radius: 6px;
              background: @base01;
            }

            .control-center.control-center {
              ${frame activeBorder}
              padding: 6px;
            }
            .control-center .widget-title > label {
              font-weight: bold;
              font-size: 1.2em;
            }
            .control-center .widget-title > button {
              border: none;
              border-radius: 6px;
              background: alpha(@base05, 0.06);
            }
            .control-center .widget-title > button:hover {
              background: alpha(@base05, 0.12);
            }
            .control-center .widget-dnd > switch {
              border: none;
              background: @base01;
            }
            .control-center .widget-dnd > switch:checked {
              background: @base0D;
            }
            .control-center .widget-mpris .widget-mpris-player {
              border: none;
              border-radius: ${rounding}px;
              background: @base01;
            }
            .control-center .control-center-list-placeholder {
              color: alpha(@base05, 0.5);
            }
            .notification-row:focus,
            .notification-group:focus {
              background: transparent;
            }
          '';
          settings = {
            positionX = "right";
            positionY = "top";
            layer = "overlay";
            notification-window-width = 380;
            relative-timestamps = true;
            control-center-margin-top = 8;
            control-center-margin-right = 8;
            control-center-margin-bottom = 8;
            notification-inline-replies = true;
            timeout = 10;
            timeout-low = 5;
            timeout-critical = 0;
            keyboard-shortcuts = true;
            image-visibility = "when-available";
            transition-time = 150;
            hide-on-clear = false;
            hide-on-action = true;
            script-fail-notify = true;
            widget-config = {
              title = {
                text = "Notification Center";
                clear-all-button = true;
                button-text = "󰆴 Clear All";
              };
              dnd = {
                text = "Do Not Disturb";
              };
              label = {
                max-lines = 1;
                text = "Notification Center";
              };
              mpris = {
                image-size = 96;
                image-radius = 7;
                blacklist = [ "playerctld" ];
              };
              volume = {
                label = "󰕾";
              };
              backlight = {
                label = "󰃟";
              };
            };
            notification-visibility = {
              kdeconnect-sms = {
                state = "shown";
                app-name = "KDE Connect";
                summary = "Messages";
                timeout = 60;
              };
              bluetooth = {
                state = "ignored";
                app-name = "Blueman";
              };
            };
            widgets = [
              "title"
              "mpris"
              "dnd"
              "notifications"
            ];
          };
        };
      };
  };
}
