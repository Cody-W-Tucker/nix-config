# Harnesses

Five coding harnesses share one set of rules, tools, skills and history, so use whichever subscription has usage left. What differs is where their work goes and which browser they can drive.

```mermaid
flowchart LR
  you(["You"])
  rules["Rules and skills"]
  tools["Shared tools"]
  h{{"Coding harnesses<br/>Claude Code, Codex, OpenCode,<br/>Pi, Antigravity"}}
  past["Past sessions"]
  trace["Langfuse"]
  media["Media storage<br/>private on the NAS"]
  g1["GAP: Codex and Antigravity<br/>are not traced"]:::gap
  g2["GAP: Browse reaches only OpenCode"]:::gap
  g3["GAP: Codex gets no broken-rule<br/>or nib warnings after edits"]:::gap
  review["Review"]
  pr["Pull request"]
  inbox["Discord Inbox"]
  board["Message board"]
  proj["Project tools"]
  interview["Project interview<br/>OpenCode only"]

  you -->|"pick by which subscription has usage left"| h
  rules -->|"written once, given to all five"| h
  rules -->|"broken rules and nib findings appended to edits<br/>in OpenCode and Antigravity"| h
  rules -->|"nib findings appended to edits in Claude Code and Pi"| h
  tools -->|"one list feeds all five"| h
  h -->|"Codex, OpenCode and Antigravity sessions<br/>are kept for searching, plus Pi sessions<br/>from the NAS outside pipeline runs"| past
  past -->|"any harness can look up past work"| h
  h -->|"Claude Code, OpenCode and Pi are traced"| trace
  trace -->|"stores media in private storage,<br/>reached through signed links via Nginx"| media
  h -.- g1
  g1 -.- trace
  h -.- g2
  g2 -.- tools
  rules -.- g3
  g3 -.- h
  h -->|"every change"| review
  review -->|"checked by a separate Pi agent"| pr
  h -->|"puts questions and recurring friction<br/>on board tasks"| board
  board -->|"sends your answer back<br/>to the waiting session"| h
  board -->|"pings you on Discord with a link<br/>to the task"| inbox
  h -->|"deliver, scaffold, audit instructions and render projects,<br/>and list needs, coverage and workarounds"| proj
  h -->|"starts a project interview<br/>to outline what you want"| interview
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Harnesses | Claude Code, Codex, OpenCode, Pi and Antigravity on both hosts; you start them from a terminal, OpenCode desktop on beast or OpenCode web. They share prompts, MCP tools and secrets. | [modules/ai/coding-agents](../../modules/ai/coding-agents) |
| Shared tools | One MCP list feeds all five harnesses, from web search to notes, bookmarks, sessions, Firecrawl and Grafana. OpenCode adds Browse, and beast adds Hex's capture server. | [mcp.nix](../../modules/ai/coding-agents/mcp.nix), [grafana-mcp.nix](../../modules/system/monitoring/grafana-mcp.nix), [hex.nix](../../modules/desktop/hex.nix) |
| Project interviews | OpenCode gets the interview plugin with the shared and project interview skills only, so you can outline a project; persona interviews stay with coding sessions in the prompts repository. | [interview.nix](../../modules/ai/interview.nix) |
| Rules and skills | One prompt and coding skill set is written once and given to each harness, including Kiwari's Nix guidance skill. Kiwari adds checks, tools and shells to projects, appends broken rules to OpenCode and Antigravity edits, and appends nib findings to edits in Claude Code, Pi, OpenCode and Antigravity. Its nib follows CodyOS's nib, so post-edit findings match the flake check. | [skills.nix](../../modules/ai/coding-agents/skills.nix), [kiwari.nix](../../modules/ai/coding-agents/kiwari.nix) |
| Past sessions | `deja` indexes Codex, OpenCode and Antigravity sessions on both hosts, plus Pi on the NAS; beast sessions reach the NAS every two hours while beast is awake, and the NAS imports them and your Hermes chats after the nightly backup. No Mistakes pipeline sessions are left out on both hosts, so their repeated instructions cannot crowd out your own. | [deja.nix](../../modules/ai/coding-agents/deja.nix), [agent-history.nix](../../modules/ai/coding-agents/agent-history.nix) |
| Review | No Mistakes runs a separate Pi agent, tests, lint and docs before pushing a pull request. Pi declares strict output in every session, not only gate runs, so skipped calls are retried, not accepted. After two rounds, reviewer and fixer switch to subq-savant-1.5 and auto-fix pauses for your decision. `tuicr` labels comments as issue, question, nitpick or praise. | [no-mistakes.yaml](../../modules/ai/coding-agents/no-mistakes.yaml), [pi.nix](../../modules/ai/coding-agents/pi.nix), [tuicr.toml](../../modules/ai/coding-agents/tuicr.toml) |
| Project tools | `kata` delivers harness changes, with its skill replacing the old `playbook-ship` delivery skill. `kiwari` scaffolds projects and, on request, audits a repository's instructions read-only, Baku renders video for them on the NAS GPU, and `kin` lists needs, coverage and workarounds for your user in any project. | [kata.nix](../../modules/development/kata.nix), [kiwari.nix](../../modules/ai/coding-agents/kiwari.nix), [kin.nix](../../modules/development/kin.nix), [baku.nix](../../modules/development/baku.nix) |
| Tracing | Langfuse records Claude Code, OpenCode and Pi, and your Hermes; No Mistakes agents use `code-review`; Kintsugi repair and diagnosis runs use `kintsugi`. The NAS runs the server and two jobs that score recent traces, and watches the tracing pipeline itself in Grafana with alerts (see [Health](monitoring.md#langfuse-tracing)). Media attachments use signed links to private MinIO storage through Nginx, while the server reaches MinIO internally. | [client.nix](../../modules/ai/langfuse/client.nix), [langfuse](../../modules/ai/langfuse), [coding-agents.nix](../../modules/ai/coding-agents/coding-agents.nix) |
| Board | All five harnesses share one board identity and token. A task records the harness, host and session that asked. Recurring friction goes quietly, without a ping. Scripts can set `BOARD_SESSION` and list a session's tasks. | [board.nix](../../modules/ai/coding-agents/board.nix) |
| Inbox | Agents no longer have an inbox skill. The command still posts to Discord for board pings and a board outage fallback; you can post too. | [inbox.nix](../../modules/ai/coding-agents/inbox.nix) |

## Shared tools

A tool added to the shared MCP list appears in every harness.

- **Who uses it:** all five harnesses read the shared list. OpenCode also has Browse. Harnesses on beast read captures through Hex's MCP server, and the NAS OpenCode session that receives one reads it through a Hex skill.
- **What it relies on:** from beast, notes, bookmarks, Firecrawl and Grafana live on the NAS and stop when it is unreachable.
- **What you can change:** add a server to the shared list once, and move Browse into that list to give every harness the browser tabs you are signed in to.

## Project interviews

OpenCode can outline a project with you before work starts.

- **Who uses it:** OpenCode, through the interview plugin and the shared and project interview skills. Persona interviews keep coming from coding sessions in the prompts repository.

## Past sessions

Work kept by deja can be picked up from any harness.

- **What goes in:** Codex, OpenCode and Antigravity sessions on both hosts, plus non-pipeline Pi on the NAS; beast's Pi and Claude sessions are omitted, as Claude runs through OpenCode and would duplicate each chat. Pipeline sessions are left out. Beast sessions reach the NAS every two hours while beast is awake; Hermes chats arrive overnight, and deja imports both after the nightly backup.
- **What comes out:** matching pieces of old sessions, found by wording and by meaning.
- **Who uses it:** all five harnesses, plus your Hermes, which searches them.
- **What it relies on:** the embedding model on the NAS, for search by meaning.
- **What you can change:** automatic recall in OpenCode, which harnesses are left out of the index, and whether pipeline sessions join it.

## Tracing

Media attachments reach storage through signed links, so a trace can carry them without exposing the bucket.

- **What goes in:** traces from Claude Code, OpenCode and Pi, media uploads and downloads from SDK clients that send attachments, and your Hermes's runs. No Mistakes agents record under `code-review`, and Kintsugi repair and diagnosis runs under `kintsugi`; other Pi sessions stay under `default`.
- **What comes out:** traces in Langfuse, scored recent traces, and signed media links.
- **Who uses it:** you reading traces, and SDK clients on the LAN or tailnet following signed links through Nginx.
- **What it relies on:** MinIO on the NAS. Langfuse signs links for the name clients resolve, but uses MinIO directly inside the NAS.

## Board

A question that needs you leaves the session and waits on Msgboard, so you can answer it without reading the session.

- **What comes out:** a task you answer or dismiss in the browser; the answer returns to the asking session. A long-running service acting for a session can list its tasks and collect answers when they arrive.
- **Who uses it:** all five harnesses, with one shared token; each task names the harness, host and session that asked.
- **What it relies on:** Msgboard on the NAS. If the board cannot take a non-quiet task, the full question goes to Discord instead and the command exits 4, distinct from other failures; a quiet task just fails.
- **What you can change:** whether a report pings you: recurring-friction tasks are quiet, questions ping with a link to the task.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Codex and Antigravity are not traced | Their runs are absent from Langfuse, so scores, prompt versions and latency views cover only the other three harnesses. | Add exporters for both in `harness/langfuse.nix` in the cognitive-assistant input, or point their OpenTelemetry at the NAS collector. |
| Browse reaches only OpenCode | Only OpenCode can work in Chromium tabs where you are signed in; the other four harnesses lose your logged-in pages. | Add the Browse MCP server to the shared list instead of OpenCode's own settings; `browse mcp` is a standard MCP server. |
| Codex gets no post-edit warnings | Codex edits get neither broken-rule nor nib findings appended, so problems flagged immediately in the other four harnesses surface only later there. | Extend Kiwari's post-edit warnings to Codex: broken rules as in OpenCode and Antigravity, and nib findings as in the other four. |
