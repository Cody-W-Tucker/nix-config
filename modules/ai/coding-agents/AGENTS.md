# Coding Agents

`den.aspects.coding-agents` is on both hosts, with `coding-agents.workstation` for beast and `coding-agents.server` for the NAS. `coding-agents.nix` selects `inputs.prompts.lib.context` per client: OpenCode and Claude Code share `opencode`, Pi uses `managed-shell`, Codex and Antigravity use `minimal-shell`. Change prompt text in `prompts`. Cognitive-Assistant supplies experiment and Langfuse integration.

- `runtime.nix` owns agent packages, rtk and agent-only env loading. `kiwari.nix` wires dev shells, turn checks, the language server and Kiwari tools. It also passes `inputs.prompts.lib.harness.interactive` to Pi sessions that No Mistakes did not start.
- `opencode.nix` owns shared settings, NAS `opencode.web`, Beast `opencode.remote` and `opencode.desktop`, and `opencode.browse` on both hosts with the NAS relay in `opencode.browse.server`.
- An integration lives with the project it integrates, even when `coding-agents` consumes it: NAS clients join `coding-agents.includes` from their owning service folder. Reserve `mcp.nix` for external servers with no single owner. `skills.nix` links coding skills to Claude Code and `~/.agents/skills`.

- Manage agents, skills, tools and configuration here. Do not edit `~/.config/opencode` or `~/.claude` directly.
- A tool brings its own skill, MCP entry, plugin and secrets in its own file. Set Home Manager options (`programs.opencode.*`, `programs.claude-code.*`, `programs.mcp.servers`) directly; the only coding-agent options are `codyos.codingAgents.skills` (one skill, two locations) and `codyos.codingAgents.agentEnvFiles` (secret env for the agents). Claude Code plugins go straight into `programs.claude-code.plugins.<name>`.
- `codyos.codingAgents.skills` carries coding skills only, plus `horae`, because coding sessions are billable client work. Skills for personal-assistant tools such as Google Workspace and the CRM ship to Hermes alone, as skill packs under `/etc/hermes/skills`, even when the tool's CLI is also installed for Cody.
- An agent-only secret goes in `codyos.codingAgents.agentEnvFiles`, never a shell profile.
- Define each MCP server once, in the file of the tool or service that owns it.
- Keep long shell behavior and agent prose in script or Markdown files, not Nix strings.
- Do not rename commands, skill paths or tool names that existing agents reference.
