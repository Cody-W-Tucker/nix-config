# Desktop

Beast boots straight into Hyprland with no greeter. One palette, launcher and bar tie the desktop together; its update badge is how beast changes get noticed.

```mermaid
flowchart TB
  you(["You, at beast"])
  session["Login and lock screen<br/>greetd, hyprlock, hypridle"]
  hypr{{"Hyprland"}}
  theme["Stylix theme"]
  bar["Waybar"]
  notif["Notification centre"]
  launch["Launcher and helpers"]
  apps["Everyday apps"]
  shell["Shell and file browser"]
  audio["PipeWire audio and devices"]
  game["Steam and GameMode"]
  rgb["Razer lighting"]
  you -->|"boots straight into"| session
  session -->|"starts"| hypr
  hypr -->|"lays out windows and workspaces for"| apps
  theme -->|"colours borders and window chrome"| hypr
  theme -->|"recolours"| bar
  theme -->|"recolours"| launch
  theme -->|"recolours"| notif
  you -->|"opens with SUPER keys"| launch
  launch -->|"focuses a running window or starts"| apps
  bar -->|"shows status and when main has updates"| you
  notif -->|"surfaces alerts and takes replies"| you
  you -->|"types in"| shell
  shell -->|"opens files in"| apps
  apps -->|"sends sound to"| audio
  you -->|"plays with"| game
  game -->|"runs inside"| hypr
  rgb -->|"stays on when the display blanks"| you
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Desktop session | greetd starts Hyprland through UWSM with no greeter; Stylix themes the session, Waybar shows status and the update badge, and Rofi focuses a running window before launching. | [`modules/desktop/`](../../modules/desktop) |
| Everyday apps and file defaults | Zen and Chromium cover web windows; terminal viewers replace an office suite, with media, PDF and text defaults. | [`zen-browser.nix`](../../modules/desktop/zen-browser.nix), [`chromium.nix`](../../modules/desktop/chromium.nix), [`kitty.nix`](../../modules/desktop/kitty.nix), [`cursor.nix`](../../modules/desktop/cursor.nix), [`vesktop.nix`](../../modules/desktop/vesktop.nix), [`obs-studio.nix`](../../modules/desktop/obs-studio.nix), [`rustdesk.nix`](../../modules/desktop/rustdesk.nix), [`kdeconnect.nix`](../../modules/desktop/kdeconnect.nix), [`xdg.nix`](../../modules/desktop/xdg.nix) |
| Shell and file browser | Zsh and Yazi are the same on both hosts and take desktop colours where Stylix runs. | [`modules/development/shell.nix`](../../modules/development/shell.nix) |
| Audio | PipeWire adds a noise-canceling microphone; a Bluetooth headset stays in music mode until switched, and Pixel Buds are tuned with `pbpctrl`. | [`modules/desktop/audio.nix`](../../modules/desktop/audio.nix) |
| Gaming and Razer lighting | Steam and GameMode run on beast; OpenRazer keeps Razer lighting on while the display blanks. | [`modules/desktop/gaming.nix`](../../modules/desktop/gaming.nix), [`modules/desktop/openrazer.nix`](../../modules/desktop/openrazer.nix) |

## Desktop session

Hyprland is the session everything visible hangs off.

- **What goes in:** boot, idle time and keys.
- **What comes out:** Hyprland starts with no greeter; unlocking releases the keyring and SSH agent. Idle locks, blanks and suspends; Stylix colours the session; the launcher focuses a running window before opening another.
- **What it relies on:** if greetd, Hyprland or keyring integration fails, the session or unlock stops.
- **What you can change:** idle steps, lock appearance, theme, binds, rules and helpers.

## Bar and notifications

The bar shows state at a glance, and its update badge is how beast changes get noticed.

- **What goes in:** live session state and the running commit against main.
- **What comes out:** Waybar shows live status; its update badge appears when main has commits not running here and runs `update` when clicked. Notifications show cards and a control centre with DND, replies and media controls.
- **What it relies on:** if Hyprland or status tools stop, indicators disappear and the update badge stops reporting.
- **What you can change:** modules, clicks, thresholds, notification rules and style.

## Audio

PipeWire is the audio graph, with one extra noise-canceling microphone.

- **What goes in:** app audio, calls, Bluetooth devices and media keys.
- **What comes out:** a normal graph plus the Noise Canceling source. A Bluetooth headset stays in music mode until you switch profile in sound settings; Pixel Buds are tuned with `pbpctrl`.
- **What it relies on:** if PipeWire or WirePlumber stops, audio and the Noise Canceling source stop.
- **What you can change:** Bluetooth profiles, filter settings and Pixel Buds settings.
