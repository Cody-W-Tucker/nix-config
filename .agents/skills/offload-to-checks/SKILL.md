---
name: offload-to-checks
description: Decide where a piece of steering for agents belongs (AGENTS.md prose, an ast-grep lint rule, the end-of-turn codyos-check, Hindsight, or nowhere) and add or retire it. Use when an agent keeps reaching for a pattern that works elsewhere but is wrong here, when instructions tell agents to run a command after every change, when a model change may have made a rule obsolete, or when auditing lint/rules.
---

# Offload to checks

Checks here steer models, not record history. A rule earns its place by correcting a habit a capable model brings from its training data that is wrong in this system, at the line where the habit shows up. Past bugs live in git history; they become a rule only if they come from such a habit.

## Where it belongs

| What it is | Where | Why |
| --- | --- | --- |
| How the system thinks: Den, change routes, judgment calls | `AGENTS.md` | Orientation no machine can decide |
| A training-data habit that is wrong here and still evaluates | `lint/rules/<id>.yml` | Corrects the habit while editing, through the ast-grep language server |
| Anything that breaks evaluation or adds a warning | Nothing new: `codyos-check` already reports it at turn end | One general check covers the whole class |
| A fact about one file or service | Hindsight, bank `codyos`, tags `source-note`, `file:<path>` | Specific knowledge, not a pattern |
| Behavior only a running system shows | The `lab-bench` skill, or evidence from the host | Only observation answers it |
| A past bug | Git history | Not steering |

## A lint rule qualifies when all hold

1. **A habit, not an accident.** Name the pattern a model writes by default and the reason it does (the usual NixOS or flake idiom, the default in every example).
2. **Wrong here for a reason this system has.** Den inclusion, the shared overlay, the address family a listener uses.
3. **Evaluation accepts it.** If the config fails to evaluate or warns, codyos-check already catches it; no rule.
4. **A machine can decide it** with almost no false alarms. Judgment stays prose.

## Write the rule

The language server sends only `message`, not `note`, so the message carries everything in two or three sentences: the habit, why it is wrong here, what to write instead. `no-comments.yml` is the model.

1. See the node kinds: `ast-grep run --lang nix --debug-query=ast -p '<snippet>' /dev/null`.
2. Write `lint/rules/<id>.yml`: `id`, `language: nix`, `severity: error`, a structural `rule`, `files`/`ignores` globs for path rules, the message. Add `fix:` when the rewrite is mechanical.
3. Write `lint/tests/<id>-test.yml` with one `invalid` snippet in the form a model would naturally write and one `valid` snippet in the house form. Add a case only for a real false positive or miss.
4. `ast-grep test --update-all`, then read the snapshot in `lint/tests/__snapshots__/`: the range must sit on the habit. Then `ast-grep test` and `ast-grep scan .` must both exit 0.
5. Fix every existing hit in the same change. A rule that cannot be clean is not ready.
6. Rule tests ignore `files:`. Check a path rule with a probe file in a matching path and `ast-grep scan .`, then delete the probe.
7. Delete the `AGENTS.md` or skill sentence the rule now carries.

## Retire rules

Read `lint/rules` when the agents move to a new model, or when the design a rule protects changes. Delete a rule whose habit no longer appears or whose reason no longer holds. A short list that steers beats a long one that remembers.

## The end-of-turn check

`codyos-check` runs when `.nix` files differ from the merge base with `origin/main`, caches the base's routing and warnings per revision, and checks each unchanged state once. Each check is one `check_*` function that calls `problem` (the agent must act; blocks the turn once) or `note` (the user sees it; the agent is not stopped). Add a check only for a class of failure evaluation can see, never for one instance.

- Test with `XDG_STATE_HOME` pointed at a scratch directory: a bad state reports and exits 1, the same state again is silent, the fixed state exits 0. `--hook=claude` answers as a Claude Code or Codex Stop hook for DIR (default PWD); `--hook=antigravity` reads the Antigravity Stop event on stdin. Remove every probe edit.
- Build it with `nix build --no-link .#codyos-check`; shellcheck runs during the build.

## Commands agents are told to run

For each "run X after changing Y" in the instructions, ask whether X can run itself: on edit (a language server), at turn end (`codyos-check`), or before the PR (the no-mistakes `lint` command or a gate). Move it there and delete the instruction. Keep an instruction only when choosing what to check takes judgment, such as which option to evaluate.
