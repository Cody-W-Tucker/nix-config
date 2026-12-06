# AI coding tools

Claude Code, OpenCode, Codex, Pi and Antigravity CLI run on both hosts with one shared set of MCP servers, skills and memory. The NAS also serves OpenCode at [opencode.homehub.tv](https://opencode.homehub.tv).

## Starting a client

On beast, open **OpenCode** from the app launcher for the local desktop app.

| Command | Starts |
| --- | --- |
| `claude` | Claude Code |
| `op` | OpenCode on this host |
| `op-` | OpenCode attached to the NAS server, already authenticated |
| `codex`, `pi`, `agy` | Codex, Pi, Antigravity CLI |

Commands that an agent runs appear prefixed with `rtk`, which shortens long output. OpenCode never updates itself; new versions arrive with `update`.

## Agent commands

Every agent command runs in the project's own environment: the project's `.envrc` when one applies, otherwise its flake's default dev shell.

If direnv blocks a file, review and approve it on the host where the agent runs. Then retry the command.

## Shared tools

All clients share these MCP servers: `deja` (past sessions), `hindsight` (memory), `qmd` (your Markdown notes), `karakeep` (bookmarks), `hister` (browsing history), `exa` (web), `context7` (library docs), `gh_grep` (GitHub code), `nixos-option-search`. On beast, `qmd` runs on the NAS and fails when the NAS is unreachable; the others keep working.

For semantic search across past sessions, run `deja doctor` on each host, then run `deja embed` if the vector index is missing or stale. Embedding sends redacted session text to the NAS. Search by exact terms still works without embeddings.

Ask an agent to write or refine a project vision to use the shared `vision` skill. It drafts from repository history and opens a review board for your decisions. The board runs through `npx`, which downloads `lavish-axi` when needed.

## Browse on beast

`op` on beast can use your Chromium profile through Browse. `op-` runs on the NAS and doesn't have access to it. After `update`, add [Browse from the Chrome Web Store](https://chromewebstore.google.com/detail/mfnicocicmmlkpjnaffgihfjhdgjkdjg) in the profile you want to use. Run `browse pair`, then enter the code under **Browse → Options → Pair with a code**. Run `browse status` to check the connection.

Browse uses the sites you're already signed in to. It works in tabs it opens or tabs you lend it from the toolbar.

## Herdr

In Herdr on beast, add the NAS under *Settings → Machines* to open its agent terminals over SSH. After `update` changes Herdr, run `hc server restart` on the NAS. Running terminals survive the restart.

## Memory

Claude Code and OpenCode add relevant memories before each prompt and save each turn. Each repository has its own bank (`/etc/nixos` → `codyos`); the `cody` bank stays with Hermes. Calls are traced to [Langfuse](ai-tools.md).

Do not paste credentials into chat: automatic memory can include prompt and response text. Pi, Codex and Antigravity CLI can use Hindsight through MCP but do not run the automatic memory hooks.

## Inbox

When an agent keeps running into something on the system, such as a missing tool or a recurring error, it posts a one-line note to the **#inbox** channel in Discord: what got in the way, where, the evidence, and the change that would remove it. The note ends with the agent and host that sent it. Hermes does not pick these notes up. Handle them in your own coding session.

To post a note yourself, run `inbox "<note>"`.

## Changing it

`update` overwrites `~/.config/opencode` and the skill folders, so edit these files instead:

| To change | Edit |
| --- | --- |
| MCP servers | [`mcp.nix`](../../modules/ai/harness/mcp.nix) |
| Shared third-party skills | [`skills.nix`](../../modules/ai/harness/skills.nix) |
| Locally authored skills | A folder in [`skills/`](../../skills/) |
| Inbox command and when agents use it | [`inbox.nix`](../../modules/ai/harness/inbox.nix) |
| Memory behavior, banks | [`hindsight/client.nix`](../../modules/ai/hindsight/client.nix) |
| Claude Code, Codex, Antigravity CLI, how agents delegate and enter project environments | [`harness.nix`](../../modules/ai/harness/harness.nix) |
| Antigravity CLI package, MCP, skills | [`antigravity.nix`](../../modules/ai/harness/antigravity.nix) |
| OpenCode, Desktop app, NAS server, `op-` | [`opencode.nix`](../../modules/ai/harness/opencode.nix) |
| Project tools agents use | [`dev-shell.nix`](../../modules/flake/dev-shell.nix) |
