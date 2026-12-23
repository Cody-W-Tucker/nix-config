# AI coding tools

Claude Code, OpenCode, Codex, Pi and Antigravity CLI run on both hosts with a shared set of MCP servers and skills. Hex's MCP server is beast-only; the NAS gets the hex CLI and the hex-annotate skill (see [Speech](speech.md)). The NAS also serves OpenCode at [opencode.homehub.tv](https://opencode.homehub.tv).
The NAS proxy waits ten minutes between OpenCode responses before it closes a session wait.

## Starting a client

On beast, open **OpenCode (Rune)** from the app launcher for the local desktop app.

| Command | Starts |
| --- | --- |
| `claude` | Claude Code |
| `op` | OpenCode on this host |
| `op-` | OpenCode attached to the NAS server, already authenticated |
| `codex`, `pi`, `agy` | Codex, Pi, Antigravity CLI |

Commands that an agent runs appear prefixed with `rtk`, which shortens long output. OpenCode never updates itself; new versions arrive with `update`.

## Agent commands

Every agent command runs in the project's flake dev shell.

## Shared tools

All clients share these MCP servers: `deja` (past sessions), `qmd` (your Markdown notes), `karakeep` (bookmarks), `hister` (browsing history), `exa` (web), `firecrawl` (web extraction and crawl), `context7` (library docs), `gh_grep` (GitHub code), `nixos-option-search`, `grafana` (metrics, logs and traces; builds dashboards). On beast only, they also share Hex (see [Speech](speech.md)). On beast, `qmd`, `grafana` and `firecrawl` run on the NAS and fail when the NAS is unreachable; the others keep working.

For semantic search across past sessions, run `deja doctor` on each host, then run `deja embed` if the vector index is missing or stale. Embedding sends redacted session text to the NAS. Search by exact terms still works without embeddings.

Agents in every harness search past sessions manually at routine points. They recall before the first edit, before plans and reviews, when concrete names surface, and before calling a change done. OpenCode also receives deja context automatically, on top of those searches. Other clients get no automatic injection, so those manual searches are their only source.

Ask an agent to write or refine a project vision to use the shared `vision` skill. It drafts from repository history and opens a review board for your decisions. The board runs through `npx`, which downloads `lavish-axi` when needed.

Ask an agent to investigate how agents work with you or to test a claim about agent behavior. The shared `research` skill finds examples in Langfuse before you decide what to keep, change or remove. The shared `experiment` skill turns a pattern you noticed into one measured change.

Ask an agent what new outcome your existing tools could unlock with one connection. The shared `capability` skill ranks each option as a numbered intervention you can pick. Ask an agent where work stalls between people or systems. The shared `boundary` skill ranks each crossing the same way, with its evidence.

## Browse

OpenCode on beast and on the NAS can use your Chromium profile through Browse. After `update`, add [Browse from the Chrome Web Store](https://chromewebstore.google.com/detail/mfnicocicmmlkpjnaffgihfjhdgjkdjg) in the profile you want to use. Run `browse pair`, then enter the code under **Browse → Options → Pair with a code**. Run `browse status` to check the connection.

Browse uses the sites you're already signed in to. It works in tabs it opens or tabs you lend it from the toolbar.

## Memory

Past coding sessions are searchable through deja, as described under [Shared tools](#shared-tools). Coding agents no longer save to Hindsight; only Hermes does. The retired `codyos` bank stops there: Cody can browse it at [memory.homehub.tv](https://memory.homehub.tv), and agents do not search it. Agent calls are traced to [Langfuse](ai-tools.md).

## Inbox

When an agent keeps running into something on the system, such as a missing tool or a recurring error, it posts a one-line note to the **#inbox** channel in Discord: what got in the way, where, the evidence, and the change that would remove it. The note ends with the agent and host that sent it. Hermes does not pick these notes up. Handle them in your own coding session.

To post a note yourself, run `inbox "<note>"`.

## Changing it

`update` overwrites `~/.config/opencode` and the skill folders, so edit the source instead. What agents receive (settings, skills, MCP servers and Inbox behavior) lives in [`modules/ai/harness/`](../../modules/ai/harness/harness.nix), with each tool owning its file. The context each agent receives lives in the `prompts` repository. Change the `prompts` source where it lives, merge, then run `nix flake update prompts` here before `update`.

| To change | Edit |
| --- | --- |
| Secrets for MCP servers and Inbox | [`mcp.nix`](../../modules/ai/harness/mcp.nix), [`inbox.nix`](../../modules/ai/harness/inbox.nix) |
| Grafana and Firecrawl MCP servers | [`grafana-mcp.nix`](../../modules/observability/grafana-mcp.nix), [`firecrawl-local.nix`](../../modules/ai/firecrawl-local.nix) |
| Hex MCP server (beast only); hex CLI and hex-annotate skill (beast and NAS) | [`hex.nix`](../../modules/apps/hex.nix) |
| Session search embedding endpoint, OpenCode auto-recall, history backups | [`deja.nix`](../../modules/ai/harness/deja.nix), [`agent-history.nix`](../../modules/ai/harness/agent-history.nix) |
| NAS OpenCode server, `op-`, Browse, which host gets the desktop app | [`opencode.nix`](../../modules/ai/harness/opencode.nix) |
| Project tools agents use | [`dev-shell.nix`](../../modules/flake/dev-shell.nix) |
