# Agent Harness

`den.aspects.harness` is the user-session AI harness every host gets. Shared Home Manager settings and skills live in Cognitive-Assistant's `harness/` and are imported here; the context each agent receives is composed in the `prompts` repository; CodyOS owns Den routing, host roles, secrets and service integration. `harness.nix` adds it to `den.default.includes` once.

- `harness.nix`: imports the shared harness, declares its local secrets and playbook needs, and routes the Beast deja client. The playbook runs agent commands in the project's flake dev shell and wires its turn check and language server.
- `opencode.nix`: NAS web server (`opencode.web`), Beast's remote alias (`opencode.remote`) and desktop role (`opencode.desktop`).

Clients of NAS services live with the service and join the harness from there: `../hindsight/client.nix` and `../langfuse/client.nix` add `hindsight.client` and `langfuse.client` to `harness.includes`.

## Rules

- Manage shared agents, skills, tools and configuration in Cognitive-Assistant's `harness/`; keep host integration here. Do not edit `~/.config/opencode` or `~/.claude` directly.
- Shared harness imports and their local secrets belong in `harness.nix`. Set Home Manager options (`programs.opencode.*`, `programs.claude-code.*`, `programs.mcp.servers`) directly; the only harness options are `codyos.harness.skills` (one skill, two harness locations) and `codyos.harness.agentEnvFiles` (secret env for the agents). Claude Code plugins go straight into `programs.claude-code.plugins.<name>`.
- `codyos.harness.skills` carries coding skills only. Skills for personal-assistant tools such as Google Workspace and the CRM ship to Hermes alone, as skill packs under `/etc/hermes/skills`, even when the tool's CLI is also installed for Cody.
- An agent-only secret goes in `codyos.harness.agentEnvFiles`, never a shell profile.
- Define each MCP server once, in the file of the tool or service that owns it.
- Keep long shell behavior and agent prose in script or Markdown files, not Nix strings.
- Do not rename commands, skill paths or tool names that existing agents reference.
