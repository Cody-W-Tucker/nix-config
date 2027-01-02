# Hermes

Cody's and Jordan's personal assistant gateways on `nas` and the Hermes Desktop client on `beast`. See [AGENTS.md](AGENTS.md) for layout and secret rules and [the Agents book page](../../../docs/src/personal-assistants.md) for capabilities and reach.

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent) | Core Hermes NixOS module, package, and desktop app | [hermes.nix](hermes.nix), [hermes-desktop.nix](hermes-desktop.nix), [_package.nix](_package.nix), [_gateway.nix](_gateway.nix) |
| [zzzubair/hermes-agenda](https://github.com/zzzubair/hermes-agenda) | Agenda plugin for Cody's Hermes | [plugins/agenda.nix](plugins/agenda.nix) |
| [NousResearch/hermes-official-plugins](https://github.com/NousResearch/hermes-official-plugins) | `advanced-delegation` plugin for Cody's Hermes | [plugins/advanced-delegation.nix](plugins/advanced-delegation.nix) |
| [googleworkspace/cli](https://github.com/googleworkspace/cli) | `gws` CLI and Google Workspace skill pack | [google-workspace/](google-workspace/) |
| [Cody-W-Tucker/prompts](https://github.com/Cody-W-Tucker/prompts) | Persona and artifact templates for Cody's Hermes | [cody/persona.nix](cody/persona.nix) |

## Files and directories

| Path | Purpose |
| --- | --- |
| [hermes.nix](hermes.nix) | Shared Hermes server aspect (`personal-assistants.server`) and venv extension option |
| [hermes-desktop.nix](hermes-desktop.nix) | Desktop client on `beast` (`personal-assistants.client`) pointing at `nas` |
| [_gateway.nix](_gateway.nix) | Shared systemd/gateway helper for running multiple Hermes instances |
| [_package.nix](_package.nix) | Shared Hermes package override and patchelf workaround helper |
| [cody/](cody/) | Cody's Hermes (`hermes-cody.nix`, `coding.nix`, `crm.nix`, `homelab.nix`, `persona.nix`) |
| [jordan/](jordan/) | Jordan's Hermes (`hermes-jordan.nix`, `second-gateway.nix`) |
| [google-workspace/](google-workspace/) | `gws` CLI, Hermes skills, and token refresh helper (`_refresh-token.py`) |
| [plugins/](plugins/) | Hermes extra plugins (`agenda.nix`, `advanced-delegation.nix`) |
