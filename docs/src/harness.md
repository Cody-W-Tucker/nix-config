# AI coding tools

Claude Code, OpenCode, Codex, Pi and Antigravity CLI stay synchronized across beast and the NAS with shared MCP tools, skills, session recall and command guardrails. The NAS also serves OpenCode in the browser at [opencode.homehub.tv](https://opencode.homehub.tv).

## Starting a client

On beast, launch **OpenCode (Rune)** from the app launcher, or start any client from the terminal:

| Command | Starts |
| --- | --- |
| `claude`, `codex`, `pi`, `agy` | Claude Code, Codex, Pi or Antigravity CLI |
| `op` / `op-` | Local OpenCode / OpenCode attached to the NAS server |
| `project new <template> <dir>` | Scaffold a new flake project from a Playbook template |

Agent commands run inside each project's flake dev shell and shorten noisy output automatically. OpenCode never self-updates; new releases arrive with `update`.

## Shared tools and skills

Every coding harness shares the same MCP servers:

| Server | Gives agents access to |
| --- | --- |
| `deja`, `qmd` | Past coding sessions across all harnesses and your Markdown notes |
| `karakeep`, `hister` | Saved bookmarks and browsing history |
| `exa`, `firecrawl`, `context7`, `gh_grep`, `nixos-option-search` | Web search, web extraction, library docs, GitHub code and NixOS options |
| `grafana` | Live metrics, logs, traces and dashboard creation |
| `hex` *(beast only)* | Dictation, meetings and Annotate captures (see [Speech](speech.md)) |

On beast, `qmd`, `grafana` and `firecrawl` run on the NAS and fail if the NAS is unreachable; the others keep working.

All harnesses also share operational skills for **vision** (drafting `STRATEGY.md` on a review board), **research** (investigating Langfuse traces), **experiment** (measuring one before-and-after change), **capability** (adjacent wins) and **boundary** (cross-system handoffs).

## Command guardrails

Ratchet inspects commands before they run across Claude Code, Codex, Antigravity CLI and OpenCode. It blocks host activation, direct pushes and bypassing commit hooks, and pauses for your approval before an agent runs pipeline checks or host builds locally.

## Memory, Browse and Inbox

- **Memory (`deja`):** Agents search past sessions automatically at routine checkpoints across every harness, and OpenCode also receives automatic recall context. Coding agents no longer write to Hindsight; traces go to [Langfuse](monitoring.md).
- **Browse:** After installing the Browse extension in Chromium and pairing it with `browse pair`, OpenCode can work in tabs you lend it using sites you are already signed in to.
- **Inbox:** When an agent hits recurring system friction, it posts a short note to **#inbox** in Discord for your next coding session (or post one yourself with `inbox "<note>"`).

## How it's built

- [Shared harness and MCP wiring](../../modules/ai/harness/harness.nix)
- [OpenCode server, desktop app and Browse](../../modules/ai/harness/opencode.nix)
- [Session search (`deja`) and history backups](../../modules/ai/harness/deja.nix)
- [Playbook hooks, Ratchet and skills](../../modules/ai/harness/playbook.nix)
- [Discord Inbox](../../modules/ai/harness/inbox.nix)
- [Project scaffolding CLI](../../modules/development/project.nix)
