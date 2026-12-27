# Graphical aspect

`den.aspects.graphical` is one aspect spread over this directory. Each file owns one concern and may contribute both `nixos` and `provides.to-users.homeManager`. `session.nix` includes it on beast.

- `session.nix`: graphics, gvfs, basic desktop packages, Wayland and NVIDIA session variables.
- `hyprland.nix`: Hyprland (UWSM + greetd), lock screen and idle. `hyprland-settings.nix`: keybinds, window rules, animations, and monitors and workspaces from `host.hardwareConfig`.
- `launcher.nix`: Rofi, with its themes in `_rofi/`. `notifications.nix`: SwayNC. `xdg.nix`: XDG directories and default apps.
- `theming.nix`: fonts and Stylix. Only this file imports Stylix, so `config.lib ? stylix` (read in `modules/shell/shell.nix`) is true only on hosts with `graphical`.
- `waybar/`: the bar, its indicators and the update badge. `_scripts/` holds the packages `launcher.nix` installs.

Applications are in `modules/apps/`. Audio, printing and gaming are their own features; there is no desktop role aspect.
