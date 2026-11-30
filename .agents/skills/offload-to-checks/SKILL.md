---
name: offload-to-checks
description: Turn a repeated instruction, a fixed bug, or a command agents are told to run into an ast-grep lint rule, a language-server diagnostic or an end-of-turn codyos-check, then delete the prose it replaces. Use after fixing a bug that could recur, when an agent breaks the same AGENTS.md rule twice, when instructions tell agents to run a command after every change, or when auditing which instructions could be enforced instead of prompted.
---

# Offload to checks

A prompt asks; a check enforces at the moment the mistake is made. Every rule that moves out of `AGENTS.md` makes the prompt shorter and puts the instruction where it is broken.

## Does it qualify?

All of these, or it stays prose:

1. **It recurs.** The bug was fixed before (`git log --grep`), or agents keep breaking the instruction.
2. **A machine can decide it** with almost no false alarms. Judgment calls ("split by inclusion", "take the upstream default") stay prose.
3. **The message alone says how to fix it.** If the agent would need to read a page first, put that page's one-line answer in the message.

## Put it in the cheapest place that can see it

| The check needs | Put it in | The agent sees it |
| --- | --- | --- |
| One file's text | `lint/rules/<id>.yml` (ast-grep) | While editing, through the ast-grep language server in OpenCode, Claude Code and nixvim; the `lint` check gates the PR |
| The evaluated config or Den routing | `packages/codyos-check/codyos-check.sh` | When its turn ends, through the Claude Code Stop hook and the OpenCode plugin |
| A built artifact | A flake check in `modules/flake/checks.nix`, or a no-mistakes gate | In the pipeline |
| A running system | The `lab-bench` skill | In a VM |

## Add an ast-grep rule

1. See the node kinds: `ast-grep run --lang nix --debug-query=ast -p '<snippet>' /dev/null`.
2. Write `lint/rules/<id>.yml`: `id`, `language: nix`, `severity: error`, a structural `rule`, `files`/`ignores` globs for path rules, and a `message` that names the fix (`no-comments.yml` is the model). Add `fix:` when the rewrite is mechanical.
3. Write `lint/tests/<id>-test.yml` with `valid` cases (include the fixed form) and `invalid` cases (include the real bug, copied from `git show <commit>`; a YAML comment can name the commit).
4. Run `ast-grep test --update-all` and read the new snapshot in `lint/tests/__snapshots__/`: each label's `start`/`end` must sit on the mistake. Then `ast-grep test` and `ast-grep scan .` must both exit 0.
5. Fix every existing hit in the same change. If the rule cannot be clean, it is not ready.
6. Rule tests ignore `files:`. Check a path rule by creating a probe file in a matching path, running `ast-grep scan .`, and deleting the probe.
7. `nix build --no-link .#checks.x86_64-linux.lint`.

## Add to the end-of-turn check

`codyos-check` runs only when `.nix` files differ from the merge base with `origin/main`, caches the base's routing and warnings per revision, and checks each unchanged state once. Each check is one `check_*` function that calls `problem` or `note`; keep those properties.

Before adding an ast-grep rule, ask whether evaluation already catches it: a deprecated attribute raises a new warning, and a misplaced module fails to evaluate. Those need no rule.

- Add a **problem** only when the agent must act; it blocks the turn once. Anything merely worth knowing is a **note**, which the user sees and the agent is not stopped for.
- Test with `XDG_STATE_HOME` pointed at a scratch directory: a bad state reports and exits 1, the same state again is silent, the fixed state exits 0. `--claude` answers in Stop-hook JSON for DIR (default PWD). Remove every probe edit.
- Build it with `nix build --no-link .#codyos-check`; shellcheck runs during the build.

## Delete the prose

In the same change, remove the `AGENTS.md` or skill sentence the check now enforces. Keep the reason only if it explains something the rule message cannot.

## Commands agents are told to run

For each "run X after changing Y" in the instructions, ask whether X can run itself: on edit (a language server), when the turn ends (`codyos-check`), or before the PR (the no-mistakes `lint` command or a gate). Move it there and delete the instruction. Keep an instruction only when choosing what to check takes judgment, such as which option to evaluate.
