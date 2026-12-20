# Checks and standards

The repo enforces its standards before merge. The no-mistakes lint step runs `nix flake check`. That run covers the four lint checks, the docs check, the `nightly-inputs` test, and the workaround probes. GitHub deploys the book on push to `main`.

## What is checked

| Check | Fails on | Runs in |
| --- | --- | --- |
| `formatting` | Nix not formatted with nixfmt. `nix fmt` corrects it. | `nix flake check` in the no-mistakes lint step |
| `statix`, `deadnix` | Lint warnings, unused bindings | `nix flake check` in the no-mistakes lint step |
| `lint` | Code that breaks a shared rule selected in `checks/playbook.yml` or a CodyOS-specific standard in `checks/rules`. OpenCode, Claude Code, Grok, and Pi show the same error while editing. | `nix flake check` in the no-mistakes lint step |
| `docs` | This book does not build, or links a repo file that does not exist | `nix flake check`, and the docs deploy |
| `nightly-inputs` | The overnight flake-lock merge boundary (validating the exact head, refusing unvalidated merges) regresses | `nix flake check` |
| Workaround probes | Upstream no longer breaks without a temporary workaround | `nix flake check` |

GitHub runs no Nix checks on pull requests.

## Agent command checks

Before an agent runs a command in this repo, ratchet blocks host activation, a direct `git push`, and `git commit --no-verify`.
You run `update` after merge; see [Building and updating](getting-started.md).

## Running them

| Command | Use |
| --- | --- |
| `nix flake check` | Run all checks: the four lint checks, `docs`, `nightly-inputs`, and the workaround probes |
| `nix build --no-link .#checks.x86_64-linux.{formatting,statix,deadnix,lint}` | Run only the four lint checks |
| `nix build .#checks.x86_64-linux.<name>` | Run one check, such as `docs` or `nightly-inputs` |
| `nix run .#host-build` | Discover and request both host closures and every check in one native build. Nix reuses the check outputs cached from `nix flake check`. Diagnostics appear only if that build fails. |
| `nixos-rebuild build --flake .#<host>` | Build a host without activating it |

The host-build gate submits every host and every check together, discovered from the flake rather than listed by hand. It catches a repair after the lint step that breaks a check. You see no comparison output on success. On failure, it shows what changed in each changed host since the base.

New files must be `git add`ed before Nix sees them.

## Weekly updates

Weekly automations propose changes for you to review; none merges on its own, and none is part of the overnight lock-only merge described in [Building and updating](getting-started.md). The `update-packages` and Renovate pull requests are drafts; Dependabot pull requests are not. The overnight run merges only the Friday flake-lock pull request (`update/flake-lock`), which now also carries Den: Den follows its upstream `latest` release tag in `flake.nix`, so it updates with `flake.lock` like every other input. Installed versions do not change until a proposed pull request is merged.

| Automation | Proposes | Review |
| --- | --- | --- |
| `update-packages` workflow (`.github/workflows/update-packages.yml`, Fridays) | A draft pull request, `update/packages`, from running `nix-update` with each ordinary package's `passthru.updateScript` (`nix-update-script`). The workflow discovers every package under `.#packages.x86_64-linux` that has one, so a new package joins by declaring `updateScript`, with no change to the workflow. | Review and merge through the usual pipeline. |
| Renovate workflow (`.github/workflows/renovate.yml`, with `renovate.json`, Fridays) | Draft pull requests from the locked Renovate, using general patterns in `renovate.json`: container image tags and digests declared in Nix modules, and npm package versions run from Nix modules. Langfuse web and worker keep literal tags and are grouped into one pull request; major versions arrive as separate pull requests. | Review and merge through the usual pipeline; a Langfuse major upgrade is its own pull request to review deliberately. |
| Dependabot (`.github/dependabot.yml`, Fridays) | Pull requests bumping GitHub Actions versions in `.github/workflows/`, grouped into one pull request. These are not drafts. | Review and merge through the usual pipeline. |

The four official Hermes plugins (homeassistant, langfuse, advanced-delegation, and google-meet) and the Langfuse Python SDK stay manually reviewed; no automation proposes them. The Neovim 99 plugin and the Hermes agenda plugin are flake inputs, so the weekly `flake.lock` pull request updates them.

## Changing it

| To change | Edit |
| --- | --- |
| The lint checks and other flake checks | [`modules/flake/checks.nix`](../../modules/flake/checks.nix) |
| The lint step and host-build gate | [`.no-mistakes.yaml`](../../.no-mistakes.yaml) |
| The host build | [`packages/host-build/package.nix`](../../packages/host-build/package.nix) |
| Shared rule selections | [`checks/playbook.yml`](../../checks/playbook.yml) |
| Lint rules | [`checks/rules`](../../checks/rules) |
| The comment rule in the agents | [`modules/ai/harness/harness.nix`](../../modules/ai/harness/harness.nix) |
| Agent command checks | [`.ratchet/checks.yaml`](../../.ratchet/checks.yaml) |
| PR checks | [`.github/workflows/`](../../.github/workflows) |
| The weekly package pull request | [`.github/workflows/update-packages.yml`](../../.github/workflows/update-packages.yml) |
| The weekly Renovate pull requests | [`.github/workflows/renovate.yml`](../../.github/workflows/renovate.yml), [`renovate.json`](../../renovate.json) |
| Dependabot workflow updates | [`.github/dependabot.yml`](../../.github/dependabot.yml) |
