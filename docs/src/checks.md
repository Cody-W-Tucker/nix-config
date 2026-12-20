# Checks and standards

The repo enforces its standards before merge. The no-mistakes lint step runs the four lint checks; `nix flake check` runs the remaining checks. GitHub deploys the book on push to `main`.

## What is checked

| Check | Fails on | Runs in |
| --- | --- | --- |
| `formatting` | Nix not formatted with nixfmt. `nix fmt` corrects it. | no-mistakes lint step, as `.#lint` |
| `statix`, `deadnix` | Lint warnings, unused bindings | no-mistakes lint step, as `.#lint` |
| `lint` | Code that breaks a shared rule selected in `checks/playbook.yml` or a CodyOS-specific standard in `checks/rules`. OpenCode, Claude Code, Grok, and Pi show the same error while editing. | no-mistakes lint step, as `.#lint` |
| `docs` | This book does not build, or links a repo file that does not exist | `nix flake check`, and the docs deploy |
| Workaround probes | Upstream no longer breaks without a temporary workaround | `nix flake check` |

GitHub runs no Nix checks on pull requests.

## Agent command checks

Before an agent runs a command in this repo, ratchet blocks host activation, a direct `git push`, and `git commit --no-verify`.
You run `update` after merge; see [Building and updating](getting-started.md).

## Running them

| Command | Use |
| --- | --- |
| `nix build --no-link .#lint` | Run the four lint checks: `formatting`, `statix`, `deadnix`, and `lint` |
| `nix flake check` | Run the remaining checks: `docs` and the workaround probes |
| `nix build .#checks.x86_64-linux.<name>` | Run one remaining check |
| `nix run .#host-build` | Request both host closures in one native build. Nix reuses outputs already in the store. Diagnostics appear only if that build fails. |
| `nixos-rebuild build --flake .#<host>` | Build a host without activating it |

The host-build gate submits every host together. You see no comparison output on success. On failure, it shows what changed in each changed host since the base.

New files must be `git add`ed before Nix sees them.

## Changing it

| To change | Edit |
| --- | --- |
| The lint checks and remaining flake checks | [`modules/flake/checks.nix`](../../modules/flake/checks.nix) |
| The lint step and host-build gate | [`.no-mistakes.yaml`](../../.no-mistakes.yaml) |
| The host build | [`packages/host-build/package.nix`](../../packages/host-build/package.nix) |
| Shared rule selections | [`checks/playbook.yml`](../../checks/playbook.yml) |
| Lint rules | [`checks/rules`](../../checks/rules) |
| The comment rule in the agents | [`modules/ai/harness/harness.nix`](../../modules/ai/harness/harness.nix) |
| Agent command checks | [`.ratchet/checks.yaml`](../../.ratchet/checks.yaml) |
| PR checks | [`.github/workflows/`](../../.github/workflows) |
