# Apps aspect

`den.aspects.apps` in `apps.nix` is the desktop applications: everyday apps, Zen and Chromium, OBS, Kitty, KDE Connect (with its firewall ports) and Obsidian. `_obsidian/` holds the plain Home Manager modules it imports.

`hex.nix` is `den.aspects.hex`, beast's dictation: Hex from its flake's Home Manager module, autostarted, with the Parakeet Unified English model downloaded to `~/.local/share/hex`. Hyprland binds `SUPER + Escape` to `hex dictation toggle` in `graphical/hyprland-settings.nix`.
