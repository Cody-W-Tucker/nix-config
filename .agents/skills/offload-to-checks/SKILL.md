---
name: offload-to-checks
description: "Where CodyOS keeps the pieces playbook-extract builds: its lint rules and tests, its end-of-turn check, and its per-file notes. Use only alongside playbook-extract, when a person runs it on this repository."
disable-model-invocation: true
---

# Offload to checks in CodyOS

`playbook-extract` decides where each piece of steering belongs, whether it earns a lint rule, and how to write, test and retire one.
This skill only says where those pieces live here.

## Where it goes in this repository

| What it is | Here |
| --- | --- |
| How the system thinks: Den, change routes, judgment calls | The nearest `AGENTS.md` |
| Anything that breaks evaluation or adds a warning | Nothing new: the turn check already reports it at turn end |
| A fact about one file or service | Hindsight, bank `codyos`, tags `source-note`, `file:<path>` |
| Behavior only a running system shows | The `lab-bench` skill, or evidence from the host |

Rules here use `language: nix` and `severity: error`; the upstream `no-comments-nix` rule is the model for a message.
The No Mistakes lint step runs `nix flake check`. Its `checks.x86_64-linux.lint` runs the rule tests, including snapshots, and scans the checkout.

## The end-of-turn check

The flake's `turn-check` is the playbook's `playbook-turn-check` composed with `lib.turnCheck`; the playbook harness runs it when a turn ends, once per unchanged state, and answers each harness in its own format.
The playbook's part lints every language in `checks/rules`, lists files git cannot see, and evaluates every host when `.nix` files or the lock differ from the merge base, reporting hosts that stop evaluating or gain warnings.
This repository adds one step, `packages/den-routing`, which notes how Den routing changed and never blocks the turn.
A new step is a package in `packages/` added to `steps` in `modules/flake/packages.nix`: it exits 1 with its report on stdout when the agent must act, and 0 otherwise; anything it prints on success reaches the person.
Add a step only for a class of failure evaluation can see, never for one instance, and offer a step every NixOS project would want back to the playbook.

- Test with `XDG_STATE_HOME` pointed at a scratch directory: a bad state reports and exits 1, the fixed state exits 0. Remove every probe edit.
- Build it with `nix build --no-link .#<step>`; shellcheck runs during the build.
