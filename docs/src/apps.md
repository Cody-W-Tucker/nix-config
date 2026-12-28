# Desktop apps, editor and hardware

The everyday apps, terminal tools and desk hardware on beast. Open apps from the launcher (`SUPER + Tab`; see [Desktop, theming and notifications](desktop.md)).

## Applications

| For | App |
| --- | --- |
| Browsing | **Zen** (default for links); Chromium as a secondary browser with casting |
| Terminal and shell | **Kitty** (closes without prompting, no bell) with Zsh |
| Notes | **Obsidian**, with `Personal` and `Base` vaults in `~/Knowledge` |
| Editor | **Neovim** (declarative NixVim config with LSP support on both hosts) |
| AI | Hermes Desktop and OpenCode (Rune) |
| Phone, chat and music | KDE Connect, Vesktop (Discord) and Feishin |
| Remote help and recording | RustDesk and OBS Studio |

After an update, any still-running desktop app from an older version triggers one "Restart to use the update" notice. Restarting the app clears it.

## Terminal extras

- `ssh- <host>` opens SSH with Kitty integration so yanks in the remote session copy to beast's clipboard.
- Piping any command into `copy` sends its output straight to the clipboard.
- `gws` (Google Workspace CLI) is available directly on the shell; `ba` (headless Blender via Baku) is available on the NAS.

## Obsidian

Opening from the launcher lands in `Personal`, and closing the window exits Obsidian. `Ctrl + M` moves a note and `Alt + Tab` / `Alt + Escape` toggle the sidebars.

- Saving a note tidies headings to Title Case and normalizes bullets (notes under `Admin/` stay untouched).
- Daily notes open in `Journal/<year>/<month>/` and carry unfinished tasks under *Outstanding Tasks* forward.
- Every edit in `Personal` commits locally as a Git backup without pushing.
- Deleting a note removes it immediately with no confirmation or trash.

## Sound, gaming and desk hardware

| For | What to expect |
| --- | --- |
| Voice calls | Pick the **Noise Canceling source** microphone for background-noise suppression. |
| Bluetooth headsets | Headsets default to music mode; switch profile in sound settings when joining a call. Media keys control playback. |
| Bluetooth pairing | Pair devices through Blueman (BLE-only devices may not pair). |
| Pixel Buds | Buttons control the selected player, not a background app. Set noise cancelling and multipoint from beast with `pbpctrl`. |
| Gaming | Steam runs with GameMode enabled. |
| Razer lighting | Adjust in Polychromatic (its tray icon does not autostart; lighting stays on when the display blanks). |

## How it's built

- [Desktop applications](../../modules/apps/apps.nix)
- [Obsidian vaults and plugins](../../modules/apps/obsidian/obsidian.nix)
- [Neovim configuration](../../modules/editor/nixvim.nix)
- [Zsh and Git shell setup](../../modules/shell/shell.nix)
- [Audio, gaming and Razer hardware](../../modules/audio.nix)
- [Stale-app restart notices](../../modules/observability/runtime-truth.nix)
