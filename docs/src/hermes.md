# Personal and household assistant (Hermes)

Hermes runs continuously on the NAS as your personal assistant, with a separate household instance for Jordan. On beast, talk with Hermes aloud through [Grok Live](speech.md#talking-to-hermes).

## Instances and memory

| Service | URL | Who & how it works |
| --- | --- | --- |
| Cody's Hermes | [hermes-cody.homehub.tv](https://hermes-cody.homehub.tv) | Your assistant; cron notices post to `#hermes-home` on Discord and memories save to the `cody` bank. |
| Jordan's Hermes | [hermes-jordan.homehub.tv](https://hermes-jordan.homehub.tv) | Separate household assistant with its own login and isolated chats/files; saves to the `jordan` bank. Both Hermeses can message each other. |
| Hindsight | [memory.homehub.tv](https://memory.homehub.tv) | Browse Hermes's `cody` and `jordan` memory banks (plus the retired read-only `codyos` coding bank). |

## What Hermes helps with

| Area | What you can ask |
| --- | --- |
| Notes, feeds and web | Search indexed notes, check unread [Miniflux](context-sources.md) articles and extract or crawl public web pages. |
| Documents | Search and read scanned documents and PDFs in [Paperless](documents.md) (available to both Cody's and Jordan's Hermes). |
| Books | Drop an EPUB into Hermes's workspace to add it to your Kobo Reading shelf (duplicates are skipped). |
| Smart home | Check and control [Home Assistant](web-apps.md) devices by room and device name. |
| Budget | Inspect [Actual Budget](web-apps.md) spending and transactions; both Hermeses confirm with their user before changing the budget. |
| Coding dispatch | Hand coding tasks off to the NAS OpenCode server. |
| Google Workspace | Triage Gmail, draft replies and add calendar events once authorized via the `hermes-ops` skill. |
| Commitments and clients | Track personal commitments and client notes on demand (ask for the list; Hermes does not nudge proactively). |

## Skills and updates

Use `/skills` in chat to toggle skills on or off; CodyOS switches preserve your toggles while restoring Nix-managed settings. Skill loads appear in [Langfuse](monitoring.md) with their published version when unmodified. Service checks and Google Workspace enrollment live in the `hermes-ops` skill.

## How it's built

- [Hermes service, secrets and peer messaging](../../modules/ai/hermes-agent/hermes-agent.nix)
- [Settings, channels and voice](../../modules/ai/hermes-agent/settings.nix)
- [Homelab, reading and budget tools](../../modules/ai/hermes-agent/homelab.nix)
- [Jordan's Hermes instance](../../modules/ai/hermes-jordan/hermes-jordan.nix)
- [Hindsight memory server](../../modules/ai/hindsight/server.nix)
- [Hermes operator skill](../../.agents/skills/hermes-ops/SKILL.md)
