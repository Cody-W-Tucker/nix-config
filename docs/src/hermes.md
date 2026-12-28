# Personal and household assistant (Hermes)

Ask Hermes for everyday things: what is on the calendar, what is for dinner, where a document went. It runs all the time on the NAS, and Jordan has a separate one.

```mermaid
{{#include maps/hermes.mmd}}
```

## Ways in

| Who | Where |
| --- | --- |
| You | The desktop app on beast, Discord, or [hermes-cody.homehub.tv](https://hermes-cody.homehub.tv) |
| Jordan | [hermes-jordan.homehub.tv](https://hermes-jordan.homehub.tv), with its own login |

Scheduled jobs post to `#hermes-home` on Discord. On beast you can also [talk to it aloud](speech.md#talking-to-hermes).

## What you both can ask

| It reaches | So either of you can say |
| --- | --- |
| Home | "Turn off the downstairs lights." |
| Recipes | "Plan dinners for this week." |
| Budget | "How much went to groceries this month?" |
| [Documents](documents.md) | "Find the car insurance letter." |
| The web | "Read this page and tell me the main points." |

Hermes asks before it changes the budget, because the change is real.

## What only you can ask

| It reaches | So you can say |
| --- | --- |
| [Notes, feeds and bookmarks](context-sources.md) | "What is unread that I would care about?" |
| Email and calendar | "Draft a reply to this and add the call." |
| Clients | "What did I promise this client?" |
| Coding work | "Hand this to a coding agent." |

Email and calendar work once you authorize Google through the `hermes-ops` skill.

## What it remembers

Each Hermes has its own chats, files and memory, so yours does not mix with Jordan's. The two can message each other. Browse what each one remembers at [memory.homehub.tv](https://memory.homehub.tv).

Settings you change in Hermes, such as the model, stay changed when CodyOS updates. Turn its skills on or off with `/skills` in chat.

## How it's built

- [Shared Hermes wiring and defaults](../../modules/agents/hermes.nix)
- [Hermes service, settings, egress and peer messaging](../../modules/agents/hermes-cody.nix)
- [Jordan's Hermes instance](../../modules/agents/hermes-jordan.nix)
- [Hindsight memory server](../../modules/context/hindsight.nix)
- [Hermes operator skill](../../.agents/skills/hermes-ops/SKILL.md)
