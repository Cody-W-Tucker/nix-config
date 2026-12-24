# CodyOS

NixOS and Home Manager for two hosts, `beast` (desktop) and `nas` (server), composed by feature with [Den](modules/AGENTS.md). Each feature is a `den.aspects.<feature>` file under `modules/`; start from the nearest existing one.

## Delivery

- Write the commit messages yourself.
- **Worktrees (PRs and stack layers):** create every worktree under `$HOME/worktrees/codyos/<branch>` with `project start <branch> "$HOME/worktrees/codyos/<branch>"` (or `--from <layer-below>` for a stack layer). Use the `playbook-ship` skill, or `project guide route`, `project guide stack` or `project guide ship`, when you need the step-by-step workflow. Never edit in `/etc/nixos` or under `~/Projects` (synced between hosts).
- **Merge:** at `checks-passed`, merge it yourself without asking; the user has authorized that for this repository. First read every commit the pipeline added, and wait while an `ask-user` finding is open or the user asked to review. `project finish <PR-number> <full-reviewed-head-SHA>` merges that exact head and fast-forwards `/etc/nixos`, which activates nothing; then remove the PR's worktree and branch as it says, once they hold nothing the PR lacks. Tell the user what merged and whether to run `update` or `update --nas`.
- **Direct to main:** only when the user says so. In `/etc/nixos`, run the `lint` command from `.no-mistakes.yaml` before committing. Do not push.
- Either way the user runs `update` afterwards. Do not run it, and never activate (`nixos-rebuild switch`/`test`/`boot`) without the user's authorization.

## Change Validation

- You do not prove the config is valid by hand.
- Before `project ship`, run nothing the pipeline runs: no `nix fmt`, `nix flake check`, linters, test suites or host builds. Ratchet asks Cody before any of them runs. For a pull request, the pipeline's run is the evidence you report from.
- While you edit, the ast-grep language server reports `checks/rules`; each message says why the usual pattern is wrong here, so follow it rather than working around it.
- When your turn ends, the flake's `turn-check` (the playbook's check plus the `den-routing` step) reports `.nix` files git cannot see and, when `.nix` files changed, the flake or any host that no longer evaluates and how Den routing changed; act on its report instead of evaluating hosts yourself. No Mistakes runs `nix flake check` for lint, evaluation warnings, documentation and workaround probes.
- Claude Code, OpenCode, Codex, Pi and Antigravity run it for you; in any other harness, run `nix run .#turn-check` yourself before you finish.
- The pipeline's `host-build` gate requests every host closure. Let Nix reuse available outputs there; do not build host closures yourself.

Check by hand only what those cannot see, with the smallest check that answers it:

- **The value a host ends up with:** `nix eval --json .#nixosConfigurations.<host>.config.<option>` on each affected host. Search finds where a value is defined; evaluation decides what the host gets.
- **What a change pulls into a closure** (wiring, a new service, a flake input): the `nix-diff-audit` skill.
- **Why routing changed:** the `den-trace` skill.
- **Why evaluation is slow or memory-heavy:** the `nix-perf` skill.
- **A package, script or generated file:** build it, e.g. `nix build --no-link .#<name>`, and run it.
- **Behavior:** claims about hardware, services, secrets or networking need evidence from the affected host. A change whose failure only shows when it runs or is used goes through the `lab-bench` skill.

A prose-only change needs only a diff review; when the test step parks a "no live-validatable surface" finding, approve it without asking the user.

## Rules

- **Vision:** if you are unsure whether a change fits the system, read the Vision section of `STRATEGY.md`. It is guidance, not a gate.
- **Before changing a file,** use deja recall (past sessions and notes saved with `remember`, naming the file): constraints live there because Nix has no comments. The retired Hindsight `codyos` bank is browsable by Cody only at memory.homehub.tv; agents do not search it. Temporary workarounds use the `playbook-workarounds` skill.
- **Nice-to-haves take the upstream default.** Configure a small convenience as its docs say, themed only through settings the tool already has (Stylix colours, not literals). Do not write a wrapper, patch or package to close a cosmetic gap; report the gap.
- **Files:** lowercase kebab-case names; match upstream package names. Put durable editing rules in the nearest `AGENTS.md`, not a README.
- **Secrets:** SOPS only, declared next to the consuming service. The user adds secrets with `sops edit` and pushes `nixos-secrets`; when they say it is pushed, run `nix flake update nixos-secrets` and commit the lock.
- **One-time cleanup is a command, not code.** When a change leaves files, state or settings behind on a host, tell the user the exact commands to run once, directly in your reply, not in docs or a README. Do not add activation scripts, `preStart` steps, tmpfiles rules or `home.activation` entries that delete or migrate leftovers.

## Playbook

Before your first edit in a session, run `nix run --inputs-from . playbook#playbook-agents -- show` and follow its output as part of this file.
It says how a change is delivered, what the checks expect, where decisions go and how work is reported.
Do not copy its text here: it comes from the playbook version this project runs, so an update brings the new text with it.
Where this file says something different about this project, this file wins.
