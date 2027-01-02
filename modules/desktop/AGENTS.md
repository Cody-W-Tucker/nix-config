# Desktop

## Session

The session is `den.aspects.desktop` itself, spread over the files below. Each file owns one concern and may contribute both `nixos` and `provides.to-users.homeManager`.

- `session.nix`: graphics, gvfs, basic desktop packages, Wayland and NVIDIA session variables.
- `hyprland.nix`: Hyprland (UWSM + greetd), lock screen and idle. `hyprland-settings.nix`: keybinds, window rules, animations, and monitors and workspaces from `host.hardwareConfig`.
- `launcher.nix`: Rofi, with its themes in `_rofi/` and scripts in `_launcher-scripts/`. `notifications.nix`: SwayNC. `xdg.nix`: XDG directories and default apps.
- `theming.nix`: fonts and Stylix. Only this file imports Stylix, so `config.lib ? stylix` (read in `modules/development/shell.nix`) is true only on hosts with `desktop`.
- `waybar/`: the bar, its indicators and the update badge.

Audio, gaming, OpenRazer and each application are their own aspects that join `desktop.includes`.

## Applications

One file per application (`kitty.nix`, `zen-browser.nix`, `kdeconnect.nix` with its firewall ports), each with its own aspect and any aliases or needs that belong to it. `obsidian/` joins `knowledge.editor`. A command-line package with no settings goes in the session file or feature that uses it.

`hex.nix` is `den.aspects.hex`, beast's dictation: Hex from its flake's Home Manager module, autostarted, with the Parakeet Unified English model downloaded to `~/.local/share/hex`. Hyprland binds `SUPER + Escape` (`hex dictation toggle`), `SUPER + Shift + Escape` (paste-last), `SUPER + Ctrl + Escape` (raw dictation), `SUPER + Alt + Escape` (cancel), `SUPER + A` (Annotate capture via Hex's `anomaly.hex:capture` global) and `SUPER + M` / `SUPER + Shift + M` (meetings record/stop) in `hyprland-settings.nix`. It enables `meetings.enabled`, routes agent actions — Annotate captures go over SSH to OpenCode on the NAS (`capture.routing.agent_host = "nas"`) — and joins `voice.dictation`. `den.aspects.hex.mcp`, in `coding-agents.workstation`, registers the `hex mcp` server in `programs.mcp.servers.hex` and brings in upstream's `hex` and `hex-personal-commands` skills through `codyos.codingAgents.skills`. `den.aspects.hex.agent-tools`, in `coding-agents` on both hosts, sets `labs.annotate_agent_tools`, brings in the `hex-annotate` skill, and patches the hex package so the router's ssh/tar resolve in the Nix store (`kintsugi.workarounds.hex-router-usr-bin`); the NAS gets that CLI and skill with no autostart and no MCP server.
