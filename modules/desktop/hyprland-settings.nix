{
  den.aspects.graphical.provides.to-users.homeManager =
    {
      config,
      host,
      lib,
      osConfig,
      pkgs,
      ...
    }:

    let
      inherit (osConfig.codyos.site) domain;
      mainMod = "SUPER";
      browser = "uwsm app -- zen-beta";
      webApp = "chromium --new-window --app";
      terminal = "kitty";

      lua = lib.generators.mkLuaInline;

      exec = cmd: lua "hl.dsp.exec_cmd(${builtins.toJSON cmd})";

      focusOrRun = appClass: cmd: lua ''hl.dsp.exec_cmd("focus-or-run '${appClass}' '${cmd}'")'';

      mkBind = options: key: description: action: {
        _args = [
          key
          action
          ({ inherit description; } // options)
        ];
      };

      execBindWith =
        options: key: description: cmd:
        mkBind options key description (exec cmd);
      execBind = execBindWith { };
      repeatingBind = execBindWith {
        locked = true;
        repeating = true;
      };
      lockedBind = execBindWith { locked = true; };
      actionBind = mkBind { };

      mouseBind = mkBind { mouse = true; };

      binds = [
        (mouseBind "${mainMod} + mouse:272" "Drag window" (lua "hl.dsp.window.drag()"))
        (mouseBind "${mainMod} + mouse:273" "Resize window" (lua "hl.dsp.window.resize()"))
        (execBind "${mainMod} + Q" "Terminal" terminal)
        (actionBind "${mainMod} + 0" "Zen browser" (focusOrRun "zen-beta" browser))
        (execBind "${mainMod} + SHIFT + Return" "Grok" "[workspace special:ai] ${webApp}=https://grok.com/")
        (execBind "${mainMod} + Tab" "App launcher" "rofi-launcher")
        (execBind "${mainMod} + V" "Clipboard history" "clipboard-history")
        (execBind "${mainMod} + SHIFT + Tab" "Media switcher" "media-switcher")
        (execBind "${mainMod} + K" "Search keybindings" "keybindings")
        (execBind "${mainMod} + R" "Set a reminder" "reminder")
        (execBind "${mainMod} + SHIFT + P" "Power menu" "power-menu")
        (execBind "${mainMod} + BackSpace" "Calculator"
          "rofi -show calc -modi calc -no-show-match -no-sort -calc-command 'echo -n \"{result}\" | wl-copy'"
        )
        (execBind "${mainMod} + S" "Copy text from the screen (OCR)"
          "PATH=${lib.makeBinPath [ pkgs.grim ]}:$PATH ${lib.getExe pkgs.normcap}"
        )
        (execBind "${mainMod} + SHIFT + S" "Screenshot a region" "${lib.getExe pkgs.grimblast} copy area")
        (execBind "${mainMod} + mouse:274" "Pick a color" "${pkgs.lib.getExe pkgs.hyprpicker} -a")
        (actionBind "${mainMod} + W" "Close window" (lua "hl.dsp.window.close()"))
        (actionBind "${mainMod} + F" "Fullscreen" (
          lua ''hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })''
        ))
        (actionBind "${mainMod} + H" "Focus left" (lua ''hl.dsp.focus({ direction = "l" })''))
        (actionBind "${mainMod} + SHIFT + H" "Move window to previous workspace" (
          lua ''hl.dsp.window.move({ workspace = "-1", follow = true })''
        ))
        (actionBind "${mainMod} + L" "Focus right" (lua ''hl.dsp.focus({ direction = "r" })''))
        (actionBind "${mainMod} + SHIFT + L" "Move window to next workspace" (
          lua ''hl.dsp.window.move({ workspace = "+1", follow = true })''
        ))
        (actionBind "${mainMod} + Return" "AI workspace" (lua ''hl.dsp.workspace.toggle_special("ai")''))
        (actionBind "${mainMod} + D" "Dev workspace" (lua ''hl.dsp.workspace.toggle_special("dev")''))
        (actionBind "${mainMod} + E" "Think workspace" (lua ''hl.dsp.workspace.toggle_special("think")''))
        (actionBind "${mainMod} + Y" "Media workspace" (lua ''
          function()
            local media = hl.get_workspace("special:media")
            if media and (media.windows > 0 or media.visible) then
              hl.dispatch(hl.dsp.workspace.toggle_special("media"))
            else
              hl.exec_cmd("media-switcher")
            end
          end''))
        (execBind "${mainMod} + P" "Hide or show the bar" "pkill -SIGUSR1 waybar")
        (execBind "${mainMod} + Escape" "Dictate" "hex dictation toggle")
        (execBind "${mainMod} + SHIFT + Escape" "Paste last dictation" "hex paste-last")
        (execBind "${mainMod} + CTRL + Escape" "Dictate without cleanup" "hex dictation toggle --raw")
        (execBind "${mainMod} + ALT + Escape" "Cancel dictation" "hex dictation cancel")
        (actionBind "${mainMod} + A" "Annotate the screen" (lua ''hl.dsp.global("anomaly.hex:capture")''))
        (execBind "${mainMod} + M" "Record a meeting" "hex meetings record")
        (execBind "${mainMod} + SHIFT + M" "Stop recording the meeting" "hex meetings stop")
      ];

      mediaBinds = [
        (repeatingBind "XF86AudioRaiseVolume" "Volume up" "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+")
        (repeatingBind "XF86AudioLowerVolume" "Volume down" "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
        (repeatingBind "XF86AudioMute" "Mute" "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
        (repeatingBind "XF86AudioMicMute" "Mute microphone" "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")
        (repeatingBind "XF86MonBrightnessUp" "Brightness up" "brightnessctl -e4 -n2 set 5%+")
        (repeatingBind "XF86MonBrightnessDown" "Brightness down" "brightnessctl -e4 -n2 set 5%-")
        (lockedBind "XF86AudioNext" "Next track" "playerctl next")
        (lockedBind "XF86AudioPause" "Pause" "playerctl play-pause")
        (lockedBind "XF86AudioPlay" "Play or pause" "playerctl play-pause")
        (lockedBind "XF86AudioPrev" "Previous track" "playerctl previous")
      ];

      rule =
        field: pattern: attrs:
        { match.${field} = pattern; } // attrs;

      bezierCurve = name: p1: p2: {
        _args = [
          name
          {
            type = "bezier";
            points = [
              p1
              p2
            ];
          }
        ];
      };

      animation =
        leaf: speed: bezier: style:
        {
          inherit leaf speed bezier;
          enabled = true;
        }
        // lib.optionalAttrs (style != null) { inherit style; };

      workspaceBinds = builtins.concatLists (
        builtins.genList (
          i:
          let
            ws = toString (i + 1);
          in
          [
            (actionBind "${mainMod} + code:1${toString i}" "Workspace ${ws}" (
              lua ''hl.dsp.focus({ workspace = "${ws}" })''
            ))
            (actionBind "${mainMod} + SHIFT + code:1${toString i}" "Move window to workspace ${ws}" (
              lua ''hl.dsp.window.move({ workspace = "${ws}" })''
            ))
          ]
        ) 9
      );
    in
    {
      wayland.windowManager.hyprland.extraConfig = ''
        local workspace_programs = {
          ["special:ai"] = ${builtins.toJSON "${webApp}=https://www.perplexity.ai/"},
          ["special:dev"] = ${builtins.toJSON terminal},
          ["special:think"] = ${builtins.toJSON "${webApp}=https://draw.${domain}/"},
        }

        hl.on("workspace.created", function(ws)
          if not ws.is_empty then return end
          local command = workspace_programs[ws.name]
          if command then
            hl.exec_cmd(command, { workspace = ws.name .. " silent" })
          end
        end)
      '';

      wayland.windowManager.hyprland.settings = {
        mainMod._var = mainMod;

        config = {
          ecosystem = {
            no_update_news = true;
            no_donation_nag = true;
          };

          animations.enabled = true;

          input = {
            numlock_by_default = true;
            follow_mouse = 1;
            sensitivity = -0.1;
            force_no_accel = 0;
            kb_layout = "us";
          };

          render.direct_scanout = 0;
          master.new_status = "master";

          general = {
            allow_tearing = false;
            border_size = 2;
            gaps_in = 2;
            gaps_out = 2;
            layout = "master";
            "col.active_border" = lib.mkForce {
              colors = [
                "rgba(${config.lib.stylix.colors.base0C}aa)"
                "rgba(${config.lib.stylix.colors.base0D}aa)"
                "rgba(${config.lib.stylix.colors.base0B}aa)"
                "rgba(${config.lib.stylix.colors.base0E}aa)"
              ];
              angle = 45;
            };
            "col.inactive_border" = lib.mkForce {
              colors = [
                "rgba(${config.lib.stylix.colors.base00}99)"
                "rgba(${config.lib.stylix.colors.base01}99)"
              ];
              angle = 45;
            };
          };

          cursor.hide_on_key_press = true;

          decoration = {
            rounding = 10;
            active_opacity = 1;
            inactive_opacity = 1;
            blur = {
              enabled = true;
              size = 6;
              passes = 2;
            };
            shadow = {
              enabled = true;
              render_power = 3;
              range = 4;
              color = lib.mkForce "rgba(1a1a1aee)";
            };
          };

          misc = {
            mouse_move_enables_dpms = true;
            key_press_enables_dpms = true;
            force_default_wallpaper = 0;
            focus_on_activate = true;
          };
        };

        bind = binds ++ mediaBinds ++ workspaceBinds;
        window_rule = [
          (rule "class" "^(kitty)$" { no_blur = true; })
          (rule "class" "^(kitty)$" { opacity = "1.0 1.0 1.0 override"; })
          (rule "initial_class" "^(Chromium-browser)$" { tile = true; })
          (rule "class"
            "^(feishin|chrome-(www\\.youtube\\.com|(audiobooks|media)\\.${lib.escapeRegex domain})__.*)$"
            {
              workspace = "special:media";
            }
          )
          (rule "title" "^(Picture-in-Picture)$" { float = true; })
          (rule "title" "^(Picture-in-Picture)$" { pin = true; })
        ]
        ++ map (title: rule "title" title { workspace = "special silent"; }) [
          "^(Firefox — Sharing Indicator)$"
          "^(Zen — Sharing Indicator)$"
          "^(.*is sharing (your screen|a window).)$"
        ];

        layer_rule = rule "namespace" "^(waybar|rofi)$" {
          blur = true;
          ignore_alpha = 0.3;
        };

        workspace_rule = host.hardwareConfig.workspace ++ [
          {
            workspace = "special:media";
            layout = "monocle";
          }
        ];
        inherit (host.hardwareConfig) monitor;

        curve = [
          (bezierCurve "easeInExpo" [ 0.7 0 ] [ 0.84 0 ])
          (bezierCurve "easeOutExpo" [ 0.16 1 ] [ 0.3 1 ])
        ];

        animation = [
          (animation "windows" 1 "easeInExpo" "slide")
          (animation "windowsIn" 1 "easeInExpo" "slide 80%")
          (animation "windowsOut" 1 "easeOutExpo" "slide 80%")
          (animation "border" 10 "default" null)
          (animation "borderangle" 8 "default" null)
          (animation "fade" 2 "default" null)
          {
            leaf = "workspaces";
            enabled = false;
          }
        ];
      };
    };
}
