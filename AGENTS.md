# CodyOS

NixOS and Home Manager for two hosts, `beast` (desktop) and `nas` (server). Each feature is a Den aspect under `modules/`; copy the nearest existing one, and read `modules/AGENTS.md` before changing how aspects reach a host.

## Working here

- When you start a change for the user, create its worktree at `$HOME/worktrees/codyos/<branch>` (`project start <branch> "$HOME/worktrees/codyos/<branch>"`, adding `--from <layer-below>` for a stack layer), and write its commit messages yourself.
- Do not edit `/etc/nixos` or anything under `~/Projects`: `/etc/nixos` is the live checkout and `~/Projects` is synced between hosts.
- You cannot activate a host: system activation needs the user's sudo password. Do not run `update` (it pulls `/etc/nixos` before asking for the password) or a Home Manager `activate` script. After a merge, tell the user whether to run `update`, `update --nas`, or both.
- Do not evaluate or build hosts to check your work; act on what turn-check and the pipeline report. For what they cannot see, use the `codyos-verify` skill. In a harness other than Claude Code, OpenCode, Codex, Pi or Antigravity, run `nix run .#turn-check` yourself before you finish.
- Before changing a file, run deja blame on it: Nix has no comments, so the reasons for a value live there.

## Rules

- Secrets: SOPS only, declared next to the consuming service. The user adds them with `sops edit` and pushes `nixos-secrets`; when they say it is pushed, run `nix flake update nixos-secrets` and commit the lock.
- Do not write a wrapper, patch or package to close a cosmetic gap. Configure the tool as its docs say, themed only through settings it already has (Stylix colours, not literals), and report the gap.
- Do not add activation scripts, `preStart` steps, tmpfiles rules or `home.activation` entries that delete or migrate leftovers. Give the user the exact one-time commands in your reply.
- Files: lowercase kebab-case names matching upstream package names. Put durable editing rules in the nearest `AGENTS.md`, not a README.
- Temporary workarounds use the `playbook-workarounds` skill.
- When unsure whether a change fits the system, read the Vision section of `STRATEGY.md`; it is guidance, not a gate.

## Playbook

Before your first edit in a session, run `nix run --inputs-from . playbook#playbook-agents -- show` and follow its output as part of this file.
It says how a change is delivered, what the checks expect, where decisions go and how work is reported.
Do not copy its text here: it comes from the playbook version this project runs, so an update brings the new text with it.
Where this file says something different about this project, this file wins.
