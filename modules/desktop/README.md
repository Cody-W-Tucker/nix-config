# Desktop

Workstation GUI, dictation, browser, theming, bar, and Obsidian setup on `beast`. See [AGENTS.md](AGENTS.md) for theming/keymap conventions and the [Desktop](../../docs/src/desktop.md), [Speak](../../docs/src/voice.md), and [Notes](../../docs/src/knowledge.md) book pages.

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [anomalyco/hex](https://github.com/anomalyco/hex) | Local voice dictation, meeting recording, and screen capture MCP/skill | [hex.nix](hex.nix) |
| [0xc000022070/zen-browser-flake](https://github.com/0xc000022070/zen-browser-flake) | Default desktop browser (`zen-browser` beta) | [zen-browser.nix](zen-browser.nix) |
| [danth/stylix](https://github.com/danth/stylix) | Unified Base16 palette, wallpaper, and font theming | [theming.nix](theming.nix) |
| [Cody-W-Tucker/nextmeeting-nix](https://github.com/Cody-W-Tucker/nextmeeting-nix) | Waybar next-meeting indicator and join shortcut | [waybar/waybar.nix](waybar/waybar.nix) |
| [akitaonrails/ai-usagebar](https://github.com/akitaonrails/ai-usagebar) | Waybar AI subscription usage meter and TUI | [waybar/waybar.nix](waybar/waybar.nix) |

## Directories and modules

| Path | Purpose |
| --- | --- |
| [obsidian/](obsidian/README.md) | Vaults, CSS snippets, hotkeys, and plugin settings |
| [waybar/](waybar/README.md) | Top bar modules, Tailscale/update indicators, and signal map |
| [_launcher-scripts/](_launcher-scripts/), [_rofi/](_rofi/) | Rofi spotlight, clipboard, keybinding, media, power, and reminder scripts and themes |
| [hyprland.nix](hyprland.nix), [hyprland-settings.nix](hyprland-settings.nix), [session.nix](session.nix) | Hyprland compositor, UWSM session, keybinds, window rules, and lock/idle |
| [hex.nix](hex.nix) | Desktop Hex dictation, agent skill, and `beast` MCP server |
| [launcher.nix](launcher.nix), [notifications.nix](notifications.nix) | Rofi launcher wiring and SwayNC notification center |
| [theming.nix](theming.nix), [cursor.nix](cursor.nix), [xdg.nix](xdg.nix) | Stylix theme, cursor, fonts, and XDG portal/MIME defaults |
| [zen-browser.nix](zen-browser.nix), [chromium.nix](chromium.nix), [kitty.nix](kitty.nix), [vesktop.nix](vesktop.nix) | Browsers, terminal, and Discord client |
| [audio.nix](audio.nix), [obs-studio.nix](obs-studio.nix), [gaming.nix](gaming.nix), [openrazer.nix](openrazer.nix), [kdeconnect.nix](kdeconnect.nix), [rustdesk.nix](rustdesk.nix) | PipeWire audio, capture, gaming, peripherals, phone link, and remote desktop |
