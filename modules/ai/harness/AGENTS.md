# Agent Harness

`den.aspects.harness` is the user-session AI harness every host gets: OpenCode, Claude Code, Codex, Pi, Antigravity CLI, their shared context, shell, skills, plugins and MCP servers. It is one aspect spread over this directory; each file owns one concern and contributes `homeManager` settings directly. `harness.nix` adds it to `den.default.includes` once.

- `harness.nix`: extra agent CLIs, Claude Code and Codex, and which context each agent reads. The prose lives in `context/*.md`.
- `runtime.nix`: rtk's command rewriting, and the OpenCode, Claude Code and Pi packages, which source `codyos.harness.agentEnvFiles` so secrets reach those three and nothing else. The agent shell comes from the playbook (`playbook.nix`).
- `opencode.nix`: everything OpenCode. Shared settings on `harness`, the NAS web server (`opencode.web`), Beast's remote alias (`opencode.remote`) and desktop app plus browse MCP (`opencode.desktop`).
- `pi.nix`, `antigravity.nix`, `deja.nix`, `inbox.nix`: one tool each, with its skill and MCP entry.
- `playbook.nix`: the playbook's Home Manager module, which wires every harness once: the project's `nix run .#turn-check` when a turn ends (a Stop hook for Claude Code, Codex and Antigravity, a plugin for OpenCode, an extension for Pi) and the ast-grep language server with the project's rules while agents edit. Grok gets the language server only; its Stop hook cannot answer the agent. It also sets `programs.playbook.shell`, so every agent command runs in the project's flake dev shell, never its `.envrc`; the playbook ships the baseline tools, and this repository's own additions for agents live in `modules/flake/dev-shell.nix`. This repository's `turn-check` is the playbook's check with `packages/den-routing` as a step.
- `mcp.nix`: MCP servers that belong to no single tool here.
- `skills.nix`: `codyos.harness.skills`, which fans each skill out to Claude Code and `~/.agents/skills`.

Clients of NAS services live with the service and join the harness from there: `../hindsight/client.nix` and `../langfuse/client.nix` add `hindsight.client` and `langfuse.client` to `harness.includes`.

## Rules

- Manage agents, skills, tools and configuration here. Do not edit `~/.config/opencode` or `~/.claude` directly.
- A tool brings its own skill, MCP entry, plugin and secrets in its own file. Set Home Manager options (`programs.opencode.*`, `programs.claude-code.*`, `programs.mcp.servers`) directly; the only harness options are `codyos.harness.skills` (one skill, two harness locations) and `codyos.harness.agentEnvFiles` (secret env for the agents). Claude Code plugins go straight into `programs.claude-code.plugins.<name>`.
- `codyos.harness.skills` carries coding skills only. Skills for personal-assistant tools such as Google Workspace and the CRM ship to Hermes alone, as starter skills under `/etc/hermes/starter-skills`, even when the tool's CLI is also installed for Cody.
- An agent-only secret goes in `codyos.harness.agentEnvFiles`, never a shell profile.
- Define each MCP server once, in the file of the tool or service that owns it.
- Keep long shell behavior and agent prose in script or Markdown files, not Nix strings.
- Do not rename commands, skill paths or tool names that existing agents reference.
