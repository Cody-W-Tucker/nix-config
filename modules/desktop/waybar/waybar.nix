{
  den.aspects.desktop.provides.to-users.homeManager =
    {
      config,
      inputs,
      lib,
      pkgs,
      ...
    }:

    let
      bar = import ./_signals.nix;
      nextmeeting = lib.getExe inputs.nextmeeting.packages.${pkgs.stdenv.hostPlatform.system}.default;
      upstreamAiUsagebar = inputs.ai-usagebar.packages.${pkgs.stdenv.hostPlatform.system}.default;
      aiUsagebar = upstreamAiUsagebar.overrideAttrs (old: {
        buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.sqlite ];
      });
      aiUsagebarCmd = lib.getExe aiUsagebar;
      badge = icon: "${icon}<span foreground='#${config.lib.stylix.colors.base0A}'><sup></sup></span>";
      hint = actions: "\n\n<small>${actions}</small>";
      barFontFamily =
        let
          inherit (config.stylix.fonts.monospace) name;
        in
        if lib.hasSuffix " Nerd Font Mono" name then lib.removeSuffix " Mono" name else name;
      usageStates = {
        warning = 80;
        critical = 90;
      };
      favorite_apps = {
        "zen-beta" = "🞋";
        "spotify" = "";
        "code" = "󰨞";
        "kitty" = "";
        "obsidian" = "";
        "feishin" = "";
        "class<chrome-www\\.youtube\\.com__.*>" = "";
        "class<chrome-media\\..*__.*>" = "";
        "class<chrome-audiobooks\\..*__library_[^_]*>" = "";
        "class<chrome-audiobooks\\..*__library_.*_latest-.*>" = "";
        "class<zen-beta> title<.*[Gg]it[Hh]ub.*>" = "";
        "class<zen-beta> title<.*[Rr]eddit.*>" = "";
        "class<zen-beta> title<.*[Ff]acebook.*>" = "";
        "class<zen-beta> title<.*[Gg]mail.*>" = "";
        "class<zen-beta> title<.*[Cc]alendar.*>" = "";
      };
    in
    {
      kintsugi.needs.status-bar = {
        experience = "The bar shows my next meeting, which I click to join, the weather, and which AI subscription still has usage left.";
        servedBy = [
          "programs.waybar"
          "home.packages.ai-usagebar"
          "home.packages.gcalcli"
          "home.packages.wttrbar"
        ];
      };

      kintsugi.workarounds.ai-usagebar-sqlite = {
        reason = "ai-usagebar bundles SQLite, but nixpkgs' cargo-setup-hook sets LIBSQLITE3_SYS_USE_PKG_CONFIG=1, so its binaries link the system SQLite, which upstream's package does not provide; aiUsagebar adds it to buildInputs. Obsolete reads true only if upstream adds sqlite to buildInputs; a fix that turns the variable off shows at review.";
        upstream = "https://github.com/akitaonrails/ai-usagebar/blob/main/nix/package.nix";
        reviewBy = "2027-02-27";
        breaks = "The ai-usagebar package fails to build or run because its Rust binaries cannot find the SQLite library they link against.";
        undo = "In modules/desktop/waybar/waybar.nix, delete the `aiUsagebar` override that appends pkgs.sqlite to buildInputs and use `upstreamAiUsagebar` for `aiUsagebarCmd`, home.packages, and the custom/ai-usage on-click.";
        keeps = "status-bar";
        obsolete = lib.any (dep: lib.getName dep == "sqlite") (upstreamAiUsagebar.buildInputs or [ ]);
      };

      home.packages = [
        aiUsagebar
        pkgs.gcalcli
      ];

      programs.waybar = {
        enable = true;
        systemd.enable = true;
        settings.mainBar = {
          position = "top";
          layer = "top";
          height = 32;
          spacing = 0;
          modules-left = [
            "group/workspaces"
            "custom/agenda"
            "custom/ai-usage"
          ];
          modules-center = [ "group/center" ];
          "group/center" = {
            orientation = "horizontal";
            modules = [
              "custom/notification"
              "clock"
              "custom/weather"
            ];
          };
          modules-right = [
            "privacy"
            "mpris"
            "pulseaudio"
            "temperature"
            "cpu"
            "memory"
            "disk"
          ];
          "hyprland/workspaces" = {
            show-special = true;
            format = "{icon} {windows}";
            window-rewrite = favorite_apps;
            window-rewrite-default = "󰏗";
          };
          "group/workspaces" = {
            orientation = "horizontal";
            drawer = {
              transition-duration = 500;
              transition-left-to-right = true;
            };
            modules = [
              "hyprland/workspaces"
              "tray"
            ];
          };
          pulseaudio = {
            format = "{icon}";
            format-bluetooth = "{icon}";
            format-muted = "󰖁";
            format-bluetooth-muted = "󰖁";
            tooltip-format =
              "{volume}% on {desc}" + hint "Left: mixer · Right: mute · Middle: mute mic · Scroll: volume";
            format-icons = {
              headphone = "";
              hands-free = "󰋍";
              headset = "󰋍";
              phone = "";
              portable = "";
              car = "";
              default = [
                ""
                ""
                ""
              ];
            };
            on-click = "pavucontrol";
            on-click-right = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
            on-click-middle = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
          };
          mpris = {
            format = "{player_icon} {title}";
            title-len = 50;
            format-paused = "{status_icon} {title}";
            player-icons.default = "";
            status-icons.paused = "";
            tooltip-format =
              "{title} · {artist}" + hint "Left: play/pause · Right: stop · Middle: next · Scroll: next/previous";
            on-click = "playerctl play-pause";
            on-click-right = "playerctl stop";
            on-click-middle = "playerctl next";
            smooth-scrolling-threshold = 1;
            on-scroll-up = "playerctl next";
            on-scroll-down = "playerctl previous";
          };
          privacy = {
            icon-spacing = 4;
            icon-size = 18;
            transition-duration = 250;
            modules =
              map
                (type: {
                  inherit type;
                  tooltip = true;
                  tooltip-icon-size = 24;
                })
                [
                  "screenshare"
                  "audio-in"
                ];
          };
          tray = {
            icon-size = 21;
            spacing = 10;
          };
          "custom/agenda" = {
            exec =
              let
                nextmeetingWithClass = pkgs.writeShellScript "nextmeeting-with-class" ''
                  ${nextmeeting} --skip-all-day-meeting --waybar --gcalcli-cmdline "gcalcli --nocolor agenda today --nodeclined --details=end --details=url --tsv" |
                    ${lib.getExe pkgs.jq} -c --arg hint ${lib.escapeShellArg (hint "Left: join · Right: calendar · Middle: refresh")} 'if (.text | startswith("No meeting")) then .text = "" else .tooltip += $hint | .text = ("󰃶 " + .text) end'
                '';
              in
              toString nextmeetingWithClass;
            on-click = nextmeeting + " --open-meet-url";
            on-click-right = "xdg-open https://calendar.google.com/calendar/u/0/r";
            format = "{}";
            return-type = "json";
            interval = 59;
            signal = bar.signal.agenda;
            on-click-middle = bar.refresh "agenda";
            tooltip = true;
          };
          clock = {
            format = "{:%a (%d) - %I:%M %p}";
            tooltip = true;
            on-click = "xdg-open https://calendar.google.com/calendar/u/0/r";
            tooltip-format =
              "<tt><small>{calendar}</small></tt>"
              + hint "Left: Google Calendar · Right: month/year · Scroll: change month";
            actions = {
              on-click-right = "mode";
              on-scroll-up = "shift_up";
              on-scroll-down = "shift_down";
            };
            calendar = {
              mode = "year";
              mode-mon-col = 3;
              weeks-pos = "left";
              on-scroll = 1;
              format = {
                months = "<span color='#ffead3'><b>{}</b></span>";
                days = "<span color='#ecc6d9'><b>{}</b></span>";
                weeks = "<span color='#99ffdd'><b>W{}</b></span>";
                weekdays = "<span color='#ffcc66'><b>{}</b></span>";
                today = "<span color='#ff6699'><b><u>{}</u></b></span>";
              };
            };
          };
          "custom/weather" = {
            format = "{}";
            tooltip = true;
            interval = 3600;
            signal = bar.signal.weather;
            on-click-right = bar.refresh "weather";
            exec = ''wttrbar --date-format "%m/%d" --location kearney+nebraska --nerd --fahrenheit --mph --observation-time --hide-conditions'';
            return-type = "json";
            on-click = "${pkgs.lib.getExe pkgs.mousam}";
          };
          "custom/ai-usage" = {
            exec = aiUsagebarCmd;
            return-type = "json";
            interval = 300;
            signal = bar.signal.ai-usage;
            on-click-right = bar.refresh "ai-usage";
            tooltip = true;
            on-click = "${lib.getExe pkgs.kitty} -e ${lib.getExe' aiUsagebar "ai-usagebar-tui"}";
            on-scroll-up = "${aiUsagebarCmd} --cycle-next";
            on-scroll-down = "${aiUsagebarCmd} --cycle-prev";
          };
          "custom/notification" = {
            tooltip-format = "Notifications" + hint "Left: panel · Right: do not disturb · Middle: clear all";
            format = "{icon} {text}";
            format-icons = {
              notification = badge "";
              none = "";
              dnd-notification = badge "";
              dnd-none = "";
              inhibited-notification = badge "";
              inhibited-none = "";
              dnd-inhibited-notification = badge "";
              dnd-inhibited-none = "";
            };
            return-type = "json";
            exec-if = "which swaync-client";
            exec = "swaync-client -swb";
            on-click = "sleep 0.1 && swaync-client -t -sw";
            on-click-right = "sleep 0.1 && swaync-client -d -sw";
            on-click-middle = "swaync-client -C";
            escape = true;
          };
          cpu = {
            format = "󰻠";
            tooltip-format = "CPU {usage}% · load {load}";
            states = usageStates;
          };
          memory = {
            interval = 30;
            format = "󰍛";
            tooltip-format = "Memory {used:0.1f}G of {total:0.1f}G";
            states = usageStates;
          };
          disk = {
            format = "󰋊";
            tooltip-format = "{percentage_free}% free on {path}";
            states = usageStates;
          };
          temperature = {
            on-click = "kitty -e btop";
            format = "󰔏";
            format-critical = "{temperatureC}°C 󰔏";
            tooltip-format = "{temperatureC}°C · {temperatureF}°F" + hint "Left: btop";
            critical-threshold = 85;
            hwmon-path-abs = "/sys/devices/platform/coretemp.0/hwmon";
            input-filename = "temp1_input";
          };
        };
        style = ''
          * {
            font-family: '${barFontFamily}', monospace;
            font-size: 14px;
            border: none;
            border-radius: 0;
            min-height: 0;
          }

          window#waybar {
            background-color: alpha(#${config.lib.stylix.colors.base00}, 0.55);
            color: #${config.lib.stylix.colors.base05};
          }

          tooltip {
            background-color: #${config.lib.stylix.colors.base00};
            border: 1px solid #${config.lib.stylix.colors.base02};
            border-radius: 8px;
          }

          .modules-left { margin-left: 8px; }
          .modules-right { margin-right: 8px; }

          .module {
            padding: 0 7px;
            color: #${config.lib.stylix.colors.base05};
            transition: color 0.2s;
          }

          #pulseaudio, #cpu, #memory, #disk, #temperature, #idle_inhibitor,
          #custom-tailscale, #custom-remote-session, #custom-update {
            font-size: 18px;
          }

          .module:hover {
            color: #${config.lib.stylix.colors.base0D};
          }

          .warning {
            color: #${config.lib.stylix.colors.base0A};
          }

          .critical, #pulseaudio.muted {
            color: #${config.lib.stylix.colors.base08};
          }

          #workspaces button {
            padding: 0 6px;
            background: transparent;
            box-shadow: none;
            color: #${config.lib.stylix.colors.base03};
            border-bottom: 2px solid transparent;
            transition: color 0.2s, border-color 0.2s;
          }
          #workspaces button.visible {
            color: #${config.lib.stylix.colors.base05};
          }
          #workspaces button.active {
            color: #${config.lib.stylix.colors.base05};
            border-bottom-color: #${config.lib.stylix.colors.base0D};
          }
          #workspaces button:hover {
            background: transparent;
            color: #${config.lib.stylix.colors.base0E};
          }
          #workspaces button.urgent {
            color: #${config.lib.stylix.colors.base08};
            border-bottom-color: #${config.lib.stylix.colors.base08};
          }

          #privacy-item {
            padding: 0 4px;
          }
          #privacy-item.screenshare { color: #${config.lib.stylix.colors.base0A}; }
          #privacy-item.audio-in { color: #${config.lib.stylix.colors.base0B}; }
          #privacy-item.audio-out { color: #${config.lib.stylix.colors.base0D}; }
        '';
      };
    };
}
