# Desktop

## Graphical aspect

`den.aspects.graphical` is one aspect spread over the files below. Each file owns one concern and may contribute both `nixos` and `provides.to-users.homeManager`. `session.nix` includes it on beast.

- `session.nix`: graphics, gvfs, basic desktop packages, Wayland and NVIDIA session variables.
- `hyprland.nix`: Hyprland (UWSM + greetd), lock screen and idle. `hyprland-settings.nix`: keybinds, window rules, animations, and monitors and workspaces from `host.hardwareConfig`.
- `launcher.nix`: Rofi, with its themes in `_rofi/`. `notifications.nix`: SwayNC. `xdg.nix`: XDG directories and default apps.
- `theming.nix`: fonts and Stylix. Only this file imports Stylix, so `config.lib ? stylix` (read in `modules/development/shell.nix`) is true only on hosts with `graphical`.
- `waybar/`: the bar, its indicators and the update badge. `_scripts/` holds the packages `launcher.nix` installs.

Audio and gaming are their own features; there is no desktop role aspect.

## Applications

`den.aspects.apps` in `apps.nix` is the desktop applications: everyday apps, Zen and Chromium, OBS, Kitty, KDE Connect (with its firewall ports) and Obsidian. `obsidian/` contributes the Obsidian part.

`hex.nix` is `den.aspects.hex`, beast's dictation: Hex from its flake's Home Manager module, autostarted, with the Parakeet Unified English model downloaded to `~/.local/share/hex`. Hyprland binds `SUPER + Escape` (`hex dictation toggle`), `SUPER + Shift + Escape` (paste-last), `SUPER + Ctrl + Escape` (raw dictation), `SUPER + Alt + Escape` (cancel), `SUPER + A` (Annotate capture via Hex's `anomaly.hex:capture` global) and `SUPER + M` / `SUPER + Shift + M` (meetings record/stop) in `hyprland-settings.nix`. It enables `meetings.enabled`, routes agent actions — Annotate captures go over SSH to OpenCode on the NAS (`capture.routing.agent_host = "nas"`) — registers the `hex mcp` server in `programs.mcp.servers.hex` (beast only), and brings in upstream's `hex` and `hex-personal-commands` skills through `codyos.harness.skills`. `den.aspects.hex.agent-tools`, on beast and the NAS, sets `labs.annotate_agent_tools`, brings in the `hex-annotate` skill, and patches the hex package so the router's ssh/tar resolve in the Nix store (`playbook.workarounds.hex-router-usr-bin`); the NAS gets that CLI and skill with no autostart and no MCP server.
