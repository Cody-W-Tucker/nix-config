# Personal and household assistant (Hermes)

Hermes runs continuously on the NAS as your personal assistant, with a separate household instance for Jordan. On beast, talk with Hermes aloud through [Grok Live](speech.md#talking-to-hermes).

## Cody's and Jordan's instances

Open your Hermes at [hermes-cody.homehub.tv](https://hermes-cody.homehub.tv). Cron results and cross-platform notices post to the `#hermes-home` Discord channel (managed in Nix, so `/sethome` resets on the next switch).

Jordan opens her own Hermes at [hermes-jordan.homehub.tv](https://hermes-jordan.homehub.tv) with her own username and password. Her chats, files and accounts stay isolated from yours. She helps with Home Assistant, Mealie recipes, documents and the shared budget — always stating a budget change and waiting for her go-ahead first. Your Hermes and Jordan's Hermes can exchange messages with each other.

## Memory (Hindsight)

Only Hermes writes to Hindsight. Your Hermes saves and recalls in the `cody` bank, while Jordan's uses the `jordan` bank. Browse both — plus the retired read-only `codyos` coding bank — at [memory.homehub.tv](https://memory.homehub.tv).

## What Hermes helps with

- **Notes, feeds and web:** Searches your indexed notes (without mounting your home directory), reads unread [Miniflux](feeds-and-bookmarks.md) articles and extracts or crawls public web pages.
- **Books:** Drop an EPUB into Hermes's workspace and ask to add it; Hermes files it onto your Kobo Reading shelf and skips duplicates.
- **Smart home and budget:** Checks [Home Assistant](web-apps.md) by room and device before acting, and inspects [Actual Budget](web-apps.md) while waiting for your confirmation before modifying transactions.
- **Coding dispatch:** Hands coding tasks off to the NAS OpenCode server.
- **Google Workspace:** Once authorized through the `hermes-ops` skill, triages Gmail, drafts replies and adds calendar events using short-lived access tokens.
- **Commitments and clients:** Tracks personal commitments and client notes on request (Hermes does not nudge proactively; ask for the list).

## Taking notes in a Google Meet

Ask Hermes in chat to join a specific Google Meet as a visible, muted note-taker. Always tell participants first and proceed only with their agreement. Hermes reads live captions without recording audio, and never joins meetings on its own or from a schedule.

## Skills and updates

Use `/skills` in chat to toggle skills on or off; CodyOS switches preserve your toggles while restoring Nix-managed settings. Skill loads appear in [Langfuse](monitoring.md) with their published version when unmodified. Service checks and Google Workspace enrollment live in the `hermes-ops` skill.

## How it's built

- [Hermes service, secrets and peer messaging](../../modules/ai/hermes-agent/hermes-agent.nix)
- [Settings, channels and voice](../../modules/ai/hermes-agent/settings.nix)
- [Homelab, reading and budget tools](../../modules/ai/hermes-agent/homelab.nix)
- [Jordan's Hermes instance](../../modules/ai/hermes-jordan/hermes-jordan.nix)
- [Hindsight memory server](../../modules/ai/hindsight/server.nix)
- [Hermes operator skill](../../.agents/skills/hermes-ops/SKILL.md)
