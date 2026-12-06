# Checks and standards

The repo enforces its standards with flake checks. The no-mistakes pipeline runs them before merge; GitHub builds the book on pull requests.

## What is checked

| Check | Fails on | Runs in |
| --- | --- | --- |
| `formatting` | Nix not formatted with nixfmt. `nix fmt` corrects it. | no-mistakes, PRs |
| `statix`, `deadnix` | Lint warnings, unused bindings | no-mistakes, PRs |
| `lint` | Code that breaks a standard in `checks/rules`. OpenCode, Claude Code, Grok, and Pi show the same error while editing. | no-mistakes |
| `docs` | This book does not build, or links a repo file that does not exist | no-mistakes, PRs, and the docs deploy |

No full `nix flake check` runs on pull requests.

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
| Lint rules | [`checks/rules`](../../checks/rules) |
| The comment rule and its message | [`checks/rules/no-comments.yml`](../../checks/rules/no-comments.yml) |
| The comment rule in the agents | [`modules/ai/harness/playbook.nix`](../../modules/ai/harness/playbook.nix) |
| PR checks | [`.github/workflows/`](../../.github/workflows) |
