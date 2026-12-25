# Desktop, theming and notifications

Beast boots straight into Hyprland with no login greeter. Unlocking the screen for the first time also unlocks your keyring and SSH agent.

A dark Catppuccin Mocha theme applies across the desktop, browsers, terminals and notifications through Stylix, paired with JetBrains Mono and Noto fonts. For dictation and talking to Hermes, see [Dictation, meetings and screen annotation](speech.md).

## Launch

| Keys | Action |
| --- | --- |
| `SUPER + Tab` | App launcher (focuses an already open app instead of starting a second copy) |
| `SUPER + Q` | Kitty terminal |
| `SUPER + 0` | Zen browser (focuses if already open) |
| `SUPER + V` | Clipboard history; picking an entry copies it |
| `SUPER + Shift + Tab` | Web search for NixOS options |
| `SUPER + Backspace` | Calculator; copies the result to the clipboard |

## Windows and workspaces

| Keys | Action |
| --- | --- |
| `SUPER + W` / `SUPER + F` | Close window / toggle fullscreen |
| `SUPER + H` / `SUPER + L` | Move focus left or right |
| `SUPER + 1`–`9` | Switch to workspace 1–9 |
| `SUPER + Shift + 1`–`9` | Move window to workspace 1–9 |
| `SUPER + Shift + H` / `L` | Move window to previous or next workspace and follow it |
| `SUPER` + LMB / RMB drag | Move or resize window |

Special workspaces toggle over your current view and launch their app on first press: `SUPER + Return` (Perplexity), `SUPER + D` (Kitty), `SUPER + E` (Excalidraw) and `SUPER + Y` (YouTube).

## Capture and utilities

| Keys | Action |
| --- | --- |
| `SUPER + Shift + S` | Region screenshot to clipboard (no file saved) |
| `SUPER + S` | Region OCR directly to clipboard |
| `SUPER` + MMB | Pick screen color to clipboard |
| `SUPER + P` | Hide or show Waybar |

## Waybar and notifications

The bar is a flat, translucent strip blurred over the desktop.

- **Left:** workspaces with window icons, next Google Calendar meeting (click to join) and AI usage.
- **Center:** notification bell (left-click for history), clock and weather.
- **Right:** privacy indicators, media, volume, temperature, CPU, memory and disk.
- Volume, CPU, memory, disk and temperature show only an icon; hover one for its number.
- CPU, memory and disk turn yellow at 80% and red at 90%.
- Temperature shows its number only when it reaches critical.
- Clicks follow one pattern: left is the main action, right is the quick toggle, middle is the secondary action, and scroll adjusts a value.
- Hovering volume, media, the next meeting, the clock, the bell or temperature shows its clicks in a small line under the tooltip.

Notifications dismiss after 10 seconds (5 seconds for low priority); critical alerts stay until closed. Hovering a card swaps its relative timestamp for a close button. Notifications carrying a two-factor code offer a one-click copy button.

## Idle and lock

| Idle time | Result |
| --- | --- |
| 15 min | Screen locks |
| 30 min | Display turns off |
| 60 min | Beast suspends (locks first so it wakes to the lock screen) |

## How it's built

- [Hyprland session and idle/lock](../../modules/graphical/hyprland.nix)
- [Keybinds and special workspaces](../../modules/graphical/hyprland-settings.nix)
- [Stylix theme and fonts](../../modules/graphical/theming.nix)
- [Waybar status bar](../../modules/graphical/_waybar/waybar.nix)
- [Notification center and cards](../../modules/graphical/notifications.nix)
- [App launcher](../../modules/graphical/launcher.nix)
