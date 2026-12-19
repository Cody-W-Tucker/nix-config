# Agent Harness

`den.aspects.harness` is the user-session AI harness every host gets: OpenCode, Claude Code, Codex, Pi, Antigravity CLI and Grok, with their shared context, shell, skills, plugins and MCP servers. It is one aspect spread over this directory; each file owns one concern and contributes `homeManager` settings directly. `harness.nix` adds it to `den.default.includes` once.

The context each agent receives is composed in the `prompts` repository. Cognitive-Assistant supplies only harness integration glue: `lib.mkContext`, the `experiment` and `langfuse` Home Manager modules, and the Langfuse OpenCode plugin package.

- `harness.nix`: extra agent CLIs, Claude Code, Codex and Antigravity CLI context, the playbook needs, and the `experiment` evaluation glue.
- `runtime.nix`: rtk command rewriting and the OpenCode, Claude Code, Codex, Pi, Antigravity CLI and Grok packages, which source `codyos.harness.agentEnvFiles` so agent-only secrets reach those agents and nothing else.
- `opencode.nix`: everything OpenCode. Shared settings on `harness`, the NAS web server (`opencode.web`), Beast's remote alias (`opencode.remote`), the desktop app (`opencode.desktop`) and the browser MCP on both hosts (`opencode.browse`), with the NAS relay opened by `opencode.browse.server`.
- `playbook.nix`: the playbook Home Manager module (`inputs.playbook.homeManagerModules.default`). The playbook runs agent commands in the project's flake dev shell, wires the project's turn check and language server, and adds its project tools.
- `pi.nix`, `antigravity.nix`, `deja.nix`, `inbox.nix`: one tool each, with its skill and MCP entry.
- `mcp.nix`: MCP servers that belong to no single tool here.
- `skills.nix`: `codyos.harness.skills`, which fans each skill out to Claude Code and `~/.agents/skills`.

Clients of NAS services live with the service and join the harness from there: `../hindsight/client.nix` and `../langfuse/client.nix` add `hindsight.client` and `langfuse.client` to `harness.includes`.

## Rules

- Manage agents, skills, tools and configuration here. Do not edit `~/.config/opencode` or `~/.claude` directly.
- A tool brings its own skill, MCP entry, plugin and secrets in its own file. Set Home Manager options (`programs.opencode.*`, `programs.claude-code.*`, `programs.mcp.servers`) directly; the only harness options are `codyos.harness.skills` (one skill, two harness locations) and `codyos.harness.agentEnvFiles` (secret env for the agents). Claude Code plugins go straight into `programs.claude-code.plugins.<name>`.
- `codyos.harness.skills` carries coding skills only. Skills for personal-assistant tools such as Google Workspace and the CRM ship to Hermes alone, as skill packs under `/etc/hermes/skills`, even when the tool's CLI is also installed for Cody.
- An agent-only secret goes in `codyos.harness.agentEnvFiles`, never a shell profile.
- Define each MCP server once, in the file of the tool or service that owns it.
- Keep long shell behavior and agent prose in script or Markdown files, not Nix strings.
- Do not rename commands, skill paths or tool names that existing agents reference.
