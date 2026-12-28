# AI coding tools

Reach for a coding agent when you want work done on CodyOS or one of your projects. You describe the outcome; it comes back as a pull request.

```mermaid
{{#include maps/harness.mmd}}
```

## Ways in

| Where you are | What you open |
| --- | --- |
| At a terminal | `claude`, `codex`, `pi` or `agy`; `op` for OpenCode, or `op-` on beast to continue on the NAS |
| At the desk | **OpenCode (Rune)** from the app launcher |
| On your phone or another computer | [opencode.homehub.tv](https://opencode.homehub.tv) |

Pick whichever has usage left. They all share the same tools, skills and rules. New versions arrive overnight on the NAS, and on beast when you run `update`.

## What it looks in

You do not have to repeat yourself, because the agent can check these on its own:

| It looks in | So you can say |
| --- | --- |
| Past sessions | "Didn't we fix this before?" |
| Your notes | "Use what I wrote about this client." |
| [Bookmarks and history](context-sources.md) | "I saved a page about this last week." |
| Web and docs | "Check how the current version does it." |
| [Live metrics and logs](monitoring.md) | "Why was the NAS slow last night?" |
| [Dictation and captures](speech.md) *(beast only)* | "Look at the capture I just recorded." |

If the NAS is unreachable, an agent on beast loses your notes, live metrics and Firecrawl; the others keep working.

Once you pair the Browse extension with `browse pair`, OpenCode can also work in Chromium tabs you lend it, on sites where you are already signed in.

## What it leaves

- **A pull request.** Review and tests run in the background first, so problems are caught before they reach you.
- **A note in Discord.** When something on the system keeps getting in its way, the agent posts to **#inbox** for a later session. Post your own with `inbox "<note>"`.

Each session is also traced in [Langfuse](monitoring.md), so you can look back at what an agent did.

## How it's built

- [Shared harness and MCP wiring](../../modules/harness/harness.nix)
- [OpenCode server, desktop app and Browse](../../modules/harness/opencode.nix)
- [Session search (`deja`) and history backups](../../modules/harness/deja.nix)
- [Playbook hooks and skills](../../modules/harness/playbook.nix)
- [Discord Inbox](../../modules/harness/inbox.nix)
- [Project scaffolding CLI](../../modules/development/project.nix)
