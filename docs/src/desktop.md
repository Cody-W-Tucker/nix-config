# Desktop, theming and notifications

Beast boots straight into Hyprland with no login greeter. Unlocking the screen for the first time also unlocks your keyring and SSH agent.

A dark Catppuccin Mocha theme applies across the desktop, browsers, terminals and notifications through Stylix, paired with JetBrains Mono and Noto fonts. For dictation and talking to Hermes, see [Dictation, meetings and screen annotation](speech.md).

## Launch

The app launcher is a compact Spotlight-style panel in the upper third of the screen with a blue accent. The calculator, media switcher, keybinding search and reminders use the same panel. Rofi's own entries, Qt settings, Kvantum and the KDE Connect Indicator are hidden from it.

| Keys | Action |
| --- | --- |
| `SUPER + Tab` | App launcher (focuses an already open app instead of starting a second copy) |
| `SUPER + Q` | Kitty terminal |
| `SUPER + 0` | Zen browser (focuses if already open) |
| `SUPER + V` | Clipboard history with a large preview of the selected text or image; Enter copies it, Shift+Enter pastes it into the focused window, and Shift+Delete removes it |
| `SUPER + Shift + Tab` | Media switcher; see [Movies, music and books](media.md#pick-media-from-the-keyboard-on-beast) |
| `SUPER + K` | Search keybindings generated from the Hyprland binds; Enter runs the selected one |
| `SUPER + R` | Quick reminder: enter "30 check the oven" or "2h call back" for a notification then, or "clear" to cancel all; pending reminders are listed |
| `SUPER + Shift + P` | Power menu with big icons for lock, suspend, log out, reboot and shut down; also in the launcher, for example by typing "reboot" |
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

Special workspaces toggle over your current view. `SUPER + Return` (Perplexity), `SUPER + D` (Kitty) and `SUPER + E` (Excalidraw) launch their app on first press. `SUPER + Y` shows or hides the media workspace when it is open or visible, and opens the media switcher when nothing is open there. Opening the media workspace no longer starts YouTube by itself.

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
- **Center:** stay-awake and Tailscale indicators, the notification bell (left-click for history), clock, weather and the update badge.
- **Right:** remote-session and privacy indicators, media, volume, temperature, CPU, memory and disk.
- Stay awake stays visible while it is on and turns yellow. While off, it fades in to the left of the notification bell when the pointer is over the middle of the bar, and clicking it toggles it.
- Tailscale stays visible while stopped or through an exit node, in red or blue. While connected, it fades in the same way. Both keep their space while hidden, so nothing on the bar moves.
- The Tailscale tooltip names the host, its Tailscale IP and the online peer count. Left-click opens the status in Kitty; right-click refreshes it.
- A red remote-session icon appears only while an inbound SSH connection is open, beside the privacy indicators. Its tooltip names each peer.
- An update badge appears in the center when main has commits this system has not run yet. Hovering it says how many commits are waiting and lists the newest five.
- Left-click the update badge to run update in a floating terminal. Right-click it to check for updates now. The badge stays hidden while this system already runs the latest main.
- Volume, CPU, memory, disk and temperature show only an icon; hover one for its number.
- CPU, memory and disk turn yellow at 80% and red at 90%.
- Temperature shows its number only when it reaches critical.
- Clicks follow one pattern: left is the main action, right is the quick toggle or a refresh, and middle is the secondary action. Scroll adjusts a value.
- Right-click refreshes weather, AI usage and Tailscale. Middle-click refreshes the next meeting.
- Hovering volume, media, the next meeting, the clock, the bell, temperature, stay awake or Tailscale shows its clicks in a small line under the tooltip.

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
- [Waybar status bar](../../modules/graphical/waybar/waybar.nix)
- [Notification center and cards](../../modules/graphical/notifications.nix)
- [App launcher](../../modules/graphical/launcher.nix)
