---
name: offload-to-checks
description: Where CodyOS keeps the pieces playbook-extract builds: its lint rules and tests, its end-of-turn check, and its per-file notes. Use only alongside playbook-extract, when a person runs it on this repository.
disable-model-invocation: true
---

# Offload to checks in CodyOS

`playbook-extract` decides where each piece of steering belongs, whether it earns a lint rule, and how to write, test and retire one.
This skill only says where those pieces live here.

## Where it goes in this repository

| What it is | Here |
| --- | --- |
| How the system thinks: Den, change routes, judgment calls | The nearest `AGENTS.md` |
| A training-data habit that is wrong here and still evaluates | `lint/rules/<id>.yml`, with its test in `lint/tests/<id>-test.yml` and snapshots in `lint/tests/__snapshots__/`; the root `sgconfig.yml` loads them |
| Anything that breaks evaluation or adds a warning | Nothing new: `codyos-check` already reports it at turn end |
| A fact about one file or service | Hindsight, bank `codyos`, tags `source-note`, `file:<path>` |
| Behavior only a running system shows | The `lab-bench` skill, or evidence from the host |

Rules here use `language: nix` and `severity: error`; `no-comments.yml` is the model for a message.
`ast-grep test` and `ast-grep scan .` must both exit 0, and `nix build --no-link .#checks.x86_64-linux.lint` runs both.

## The end-of-turn check

`codyos-check` is the flake's `turn-check`; the playbook harness runs it when a turn ends, once per unchanged state, and answers each harness in its own format.
It acts when `.nix` files differ from the merge base with `origin/main`, and caches the base's routing and warnings per revision.
Each check is one `check_*` function that calls `problem` (the agent must act; blocks the turn once) or `note` (the user sees it; the agent is not stopped).
Add a check only for a class of failure evaluation can see, never for one instance.

- Test with `XDG_STATE_HOME` pointed at a scratch directory: a bad state reports and exits 1, the fixed state exits 0. Remove every probe edit.
- Build it with `nix build --no-link .#codyos-check`; shellcheck runs during the build.
