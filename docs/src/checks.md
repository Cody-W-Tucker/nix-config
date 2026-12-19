# Checks and standards

The repo enforces its standards with flake checks. The no-mistakes pipeline runs them before merge; GitHub deploys the book on push to `main`.

## What is checked

| Check | Fails on | Runs in |
| --- | --- | --- |
| `formatting` | Nix not formatted with nixfmt. `nix fmt` corrects it. | no-mistakes |
| `statix`, `deadnix` | Lint warnings, unused bindings | no-mistakes |
| `lint` | Code that breaks a shared rule selected in `checks/playbook.yml` or a CodyOS-specific standard in `checks/rules`. OpenCode, Claude Code, Grok, and Pi show the same error while editing. | no-mistakes |
| `docs` | This book does not build, or links a repo file that does not exist | no-mistakes and the docs deploy |

GitHub runs no Nix checks on pull requests.

## Agent command checks

Before an agent runs a command in this repo, ratchet blocks host activation, a direct `git push`, and `git commit --no-verify`.
You run `update` after merge; see [Building and updating](getting-started.md).

## Running them

| Command | Use |
| --- | --- |
| `nix flake check` | Evaluate both hosts and run every check |
| `nix build .#checks.x86_64-linux.<name>` | Run one check |
| `nixos-rebuild build --flake .#<host>` | Build a host without activating it |

New files must be `git add`ed before Nix sees them.

## Changing it

| To change | Edit |
| --- | --- |
| The checks | [`modules/flake/checks.nix`](../../modules/flake/checks.nix) |
| Shared rule selections | [`checks/playbook.yml`](../../checks/playbook.yml) |
| Lint rules | [`checks/rules`](../../checks/rules) |
| The comment rule in the agents | [`modules/ai/harness/harness.nix`](../../modules/ai/harness/harness.nix) |
| Agent command checks | [`.ratchet/checks.yaml`](../../.ratchet/checks.yaml) |
| PR checks | [`.github/workflows/`](../../.github/workflows) |
