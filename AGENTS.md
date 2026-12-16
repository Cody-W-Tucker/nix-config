# CodyOS

NixOS and Home Manager for two hosts, `beast` (desktop) and `nas` (server), composed by feature with [Den](modules/AGENTS.md). Each feature is a `den.aspects.<feature>` file under `modules/`; start from the nearest existing one.

## Making changes

Pick the route before writing any repository file. Write the commit messages yourself. No explicit direct-to-main authorization means the PR route; create its worktree before the first repository write.

- **Pull request (default):** use `project start <branch> "$HOME/worktrees/codyos/<branch>"`. Never edit in `/etc/nixos` or under `~/Projects` (synced between hosts). Commit in the worktree and run `project ship` with the user's request as the intent; an expired wait is not a failure, so reattach with `project ship` and no arguments. Bring every `ask-user` finding to the user and share the PR link at `checks-passed`. `project status` prints the PR's head, the commits the pipeline added, and the finish command for that head. Merge it yourself at `checks-passed`, without asking: the user has authorized that for this repository. First read every commit the pipeline added, and wait while an `ask-user` finding is open or the user asked to review. `project finish <PR-number> <full-reviewed-head-SHA>` merges that exact head and fast-forwards `/etc/nixos`, which activates nothing; then remove the PR's worktree and branch as it says, once they hold nothing the PR lacks. Tell the user what merged and whether to run `update` or `update --nas`.
- **Direct to main:** only when the user says so. In `/etc/nixos`, run the `lint` command from `.no-mistakes.yaml` before committing. Do not push.

Either way the user runs `update` afterwards. Do not run it, and never activate (`nixos-rebuild switch`/`test`/`boot`) without the user's authorization.

## Change Validation

- You do not prove the config is valid by hand.
- While you edit, the ast-grep language server reports `checks/rules`; each message says why the usual pattern is wrong here, so follow it rather than working around it.
- When your turn ends, the flake's `turn-check` (the playbook's check plus the `den-routing` step) reports `.nix` files git cannot see and, when `.nix` files changed, the flake or any host that no longer evaluates and how Den routing changed; act on its report instead of evaluating hosts yourself. `checks/rules` hits and evaluation warnings come from `nix flake check` in the pipeline's lint.
- Claude Code, OpenCode, Codex, Pi and Antigravity run it for you; in any other harness, run `nix run .#turn-check` yourself before you finish.
- The pipeline's `host-build` gate builds every host whose closure changed, so do not build host closures either.

Check by hand only what those cannot see, with the smallest check that answers it:

- **The value a host ends up with:** `nix eval --json .#nixosConfigurations.<host>.config.<option>` on each affected host. Search finds where a value is defined; evaluation decides what the host gets.
- **What a change pulls into a closure** (wiring, a new service, a flake input): the `nix-diff-audit` skill.
- **Why routing changed:** the `den-trace` skill.
- **A package, script or generated file:** build it, e.g. `nix build --no-link .#<name>`, and run it.
- **Behavior:** claims about hardware, services, secrets or networking need evidence from the affected host. A change whose failure only shows when it runs or is used goes through the `lab-bench` skill.

A prose-only change needs only a diff review; when the test step parks a "no live-validatable surface" finding, approve it without asking the user. Report a check as passed only from its exit status and output; do not hide the status behind `| head` or `| tail`, and a pending check has not passed.

## Rules

- **Before completing a report,** verify every requested acceptance criterion with direct evidence from sources you opened in the current session.
- **Vision:** if you are unsure whether a change fits the system, read the Vision section of `STRATEGY.md`. It is guidance, not a gate.
- **Docs:** the no-mistakes document step writes `docs/src/`. For a docs request, pass the intent through `project ship`; edit pages yourself only when the user explicitly tells you to, by the rules `playbook-docs rules` prints. To learn what normal looks like for a feature, read its page.
- **Before changing a file,** recall its Hindsight notes (bank `codyos`, tags `source-note`, `file:<path>`): constraints live there because Nix has no comments. Temporary workarounds use the `playbook-workarounds` skill.
- **Nice-to-haves take the upstream default.** Configure a small convenience as its docs say, themed only through settings the tool already has (Stylix colours, not literals). Do not write a wrapper, patch or package to close a cosmetic gap; report the gap.
- **Files:** lowercase kebab-case names; match upstream package names. Put durable editing rules in the nearest `AGENTS.md`, not a README.
- **Secrets:** SOPS only, declared next to the consuming service. The user adds secrets with `sops edit` and pushes `nixos-secrets`; when they say it is pushed, run `nix flake update nixos-secrets` and commit the lock.
- **One-time cleanup is a command, not code.** When a change leaves files, state or settings behind on a host, tell the user the exact commands to run once, directly in your reply, not in docs or a README. Do not add activation scripts, `preStart` steps, tmpfiles rules or `home.activation` entries that delete or migrate leftovers.
- **Before a summary or commit,** read `git status` and the full diff of every changed path, not `--stat`, and name the changed files. Do not summarize from `--shortstat`, cached output, or selective diffs.
