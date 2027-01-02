# Coding Agents

Shared configuration for OpenCode, Claude Code, Codex, Pi, and Antigravity across `beast` and `nas`. See [AGENTS.md](AGENTS.md) for wiring rules and [the Harnesses book page](../../../docs/src/coding-agents.md) for the full system view.

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/kiwari](https://github.com/Cody-W-Tucker/kiwari) | Project standards, dev-shell setup, `turn-check`, post-edit lint/`nib` warnings, and GitHub PR gate | [kiwari.nix](kiwari.nix), [checks.nix](../../flake/checks.nix), [kiwari-pr.yml](../../../.github/workflows/kiwari-pr.yml) |
| [Cody-W-Tucker/kata](https://github.com/Cody-W-Tucker/kata) | Worktree, PR, stack, and epic delivery CLI (`kata`) and skill | [kata.nix](../../development/kata.nix) |
| [Cody-W-Tucker/kintsugi](https://github.com/Cody-W-Tucker/kintsugi) | System `needs`, coverage checks, workarounds, and alert-driven repair (`kin`) | [kin.nix](../../development/kin.nix) |
| [Cody-W-Tucker/Cognitive-Assistant](https://github.com/Cody-W-Tucker/Cognitive-Assistant) | Shared harness skills, `experiment` workflow, and Langfuse OTEL/plugin wiring | [coding-agents.nix](coding-agents.nix), [client.nix](../langfuse/client.nix) |
| [Cody-W-Tucker/prompts](https://github.com/Cody-W-Tucker/prompts) | Base harness system prompts (`opencode`, `managed-shell`, `minimal-shell`), interactive context, `vision` skill, `acpx`/`lavish-axi` | [coding-agents.nix](coding-agents.nix), [kiwari.nix](kiwari.nix) |
| [kunchenguid/no-mistakes](https://github.com/kunchenguid/no-mistakes) | Local PR validation daemon (review, test, lint, docs) | [no-mistakes.yaml](no-mistakes.yaml), [.no-mistakes.yaml](../../../.no-mistakes.yaml) |
| [vshulcz/deja-vu](https://github.com/vshulcz/deja-vu) | Cross-session transcript indexing and semantic recall (`deja`) | [deja.nix](deja.nix), [_deja-embedding.nix](_deja-embedding.nix), [agent-history.nix](agent-history.nix) |
| [numtide/llm-agents.nix](https://github.com/numtide/llm-agents.nix) | Packaged harness CLIs and tools (`opencode`, `claude-code`, `pi`, `grok`, `rtk`, `tuicr`, `gnhf`, `deja-vu`, `no-mistakes`) | [coding-agents.nix](coding-agents.nix), [runtime.nix](runtime.nix), [opencode.nix](opencode.nix) |

## How the stack fits together

- **Kiwari** defines the project baseline: dev shells, `turn-check`, ast-grep/docs checks, post-edit warnings, and the GitHub `kiwari-pr.yml` PR gate.
- **Kata** owns branch and worktree delivery (`start`, `submit`, `land`, stacks, and epics), driving No Mistakes and GitHub PRs.
- **No Mistakes** runs the local validation pipeline (automated review, tests, lint, docs) before a branch can pass the Kiwari PR gate.
- **Kintsugi** tracks user-facing `needs`, coverage, temporary workarounds, and Prometheus alert-to-repair protocols on the hosts.
- **Cognitive-Assistant** and **prompts** supply the shared harness context, skills, research/experiment tooling, and Langfuse instrumentation across all five harnesses.

## Files here

| File / Dir | Purpose |
| --- | --- |
| [coding-agents.nix](coding-agents.nix) | Shared `coding-agents` aspect: prompt selection, skills, `gnhf`, `tuicr`, `no-mistakes` config |
| [kiwari.nix](kiwari.nix) | Wires `programs.kiwari`, interactive Pi context, and Kiwari skills |
| [skills.nix](skills.nix) | Defines `codyos.codingAgents.skills` and symlinks skills to `~/.agents/skills` and Claude Code |
| [runtime.nix](runtime.nix) | Installs harness binaries, `rtk` hooks, and `codyos.codingAgents.agentEnvFiles` wrapper |
| [opencode.nix](opencode.nix) | OpenCode desktop/web/remote modes and `opencode.browse` relay |
| [pi.nix](pi.nix) | Pi coding agent settings and strict-mode model compatibility |
| [antigravity.nix](antigravity.nix) | Antigravity CLI enablement and skill wiring |
| [deja.nix](deja.nix), [_deja-embedding.nix](_deja-embedding.nix) | `deja` CLI, MCP server, OpenCode auto-recall plugin, exclusions, and NAS embedding endpoint |
| [agent-history.nix](agent-history.nix), [agent-history/](agent-history/) | Syncs `beast` sessions to `nas` and imports `deja` history nightly |
| [board.nix](board.nix), [board/](board/) | `board` CLI and skill for posting questions/tasks to Msgboard |
| [inbox.nix](inbox.nix) | `inbox` CLI for posting alerts/updates to Discord |
| [mcp.nix](mcp.nix) | Shared external MCP servers (`exa`, `context7`, `gh_grep`, `nixos-option-search`) |
| [no-mistakes.yaml](no-mistakes.yaml) | User-level No Mistakes agent default (`pi`), auto-fix limit, and reviewer/fixer escalation after round 2 |
| [tuicr.toml](tuicr.toml) | Comment-label configuration for `tuicr` |
