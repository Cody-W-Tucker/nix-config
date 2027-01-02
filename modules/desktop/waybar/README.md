# Waybar

Desktop status bar configuration, custom indicators, and refresh signals on `beast`. See [the Desktop book page](../../../docs/src/desktop.md).

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/nextmeeting-nix](https://github.com/Cody-W-Tucker/nextmeeting-nix) | `custom/agenda` widget and click-to-join Google Meet action | [waybar.nix](waybar.nix) |
| [akitaonrails/ai-usagebar](https://github.com/akitaonrails/ai-usagebar) | `custom/ai-usage` widget and TUI launcher | [waybar.nix](waybar.nix) |

## Files here

| File | Purpose |
| --- | --- |
| [waybar.nix](waybar.nix) | Main Waybar bar layout, Stylix CSS styling, calendar, weather, audio, and system monitors |
| [indicators.nix](indicators.nix) | Custom Tailscale status and remote-session indicators |
| [update.nix](update.nix) | Pending-commits/rebuild update badge polling `/etc/nixos` against `origin/main` |
| [_signals.nix](_signals.nix) | Shared `RTMIN` signal numbers and `pkill` refresh helper |
