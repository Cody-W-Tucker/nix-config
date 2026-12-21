# Checks and standards

The repo enforces its standards before merge. The no-mistakes lint step runs `nix fmt && nix flake check`. That run covers the five lint checks, the docs check, the `nightly-inputs` test, and the workaround probes. GitHub deploys the book on push to `main`.

## What is checked

| Check | Fails on | Runs in |
| --- | --- | --- |
| `formatting` | Nix, Python, or shell not formatted by treefmt (nixfmt, `ruff format`, shfmt with two-space, indented case). `nix fmt` corrects it. The same treefmt definition is both `nix fmt` and this check | `nix flake check` in the no-mistakes lint step |
| `ruff` | Python findings under ruff's default rules. `ruff.toml` only declares `machine`, which the NixOS test driver injects into the lab-bench scenarios | `nix flake check` in the no-mistakes lint step |
| `statix`, `deadnix` | Lint warnings, unused bindings | `nix flake check` in the no-mistakes lint step |
| `lint` | Code that breaks a shared rule selected in `checks/playbook.yml` or a CodyOS-specific standard in `checks/rules`. OpenCode, Claude Code, Grok, and Pi show the same error while editing. | `nix flake check` in the no-mistakes lint step |
| `docs` | This book does not build, or links a repo file that does not exist | `nix flake check`, and the docs deploy |
| `nightly-inputs` | The overnight flake-lock merge boundary (validating the exact head, refusing unvalidated merges) regresses | `nix flake check` |
| Workaround probes | Upstream no longer breaks without a temporary workaround | `nix flake check` |

GitHub runs no Nix checks on pull requests.

## Agent command checks

In Claude Code, Codex, Antigravity CLI, and OpenCode, ratchet checks a command before it runs.
It blocks host activation, a direct `git push`, and `git commit --no-verify`.
Ratchet also asks you before an agent runs the formatting, flake checks, host builds, or linters the pipeline runs.
You run `update` after merge; see [Building and updating](getting-started.md).

## Running them

| Command | Use |
| --- | --- |
| `nix flake check` | Run all checks: the five lint checks, `docs`, `nightly-inputs`, and the workaround probes |
| `nix build --no-link .#checks.x86_64-linux.{formatting,ruff,statix,deadnix,lint}` | Run only the five lint checks |
| `nix build .#checks.x86_64-linux.<name>` | Run one check, such as `docs` or `nightly-inputs` |
| `nix run .#host-build` | Discover and request both host closures and every check in one native build. Nix reuses the check outputs cached from `nix flake check`. Diagnostics appear only if that build fails. It also verifies each candidate's `default.target` ordering. |
| `nixos-rebuild build --flake .#<host>` | Build a host without activating it |

The host-build gate submits every host and every check together, discovered from the flake rather than listed by hand. It catches a repair after the lint step that breaks a check. You see no comparison output on success. On failure, it shows what changed in each changed host since the base. A systemd ordering cycle fails the gate even when the build itself succeeds, because systemd can drop affected jobs and still exit 0 at boot.

New files must be `git add`ed before Nix sees them.

## Scheduled updates

The overnight run merges the Friday flake-lock pull request (`update/flake-lock`) described in [Building and updating](getting-started.md). It first enforces that the bot's pull request changes only `flake.lock`, then runs [`nix run .#update-external-packages`](../../packages/update-external-packages/package.nix) on the same branch, commits any `packages/` changes there, and sends everything through No Mistakes together. If a package update script fails, that night's merge stops and the job hands over to the escalation session. Den follows its upstream `latest` release tag in `flake.nix`, so it updates with `flake.lock` like every other input. Container images and npm versions stay outside the overnight merge on Renovate draft pull requests; Dependabot pull requests are not drafts. Installed versions do not change until a proposed pull request is merged.

| Automation | Proposes | Review |
| --- | --- | --- |
| [`nix run .#update-external-packages`](../../packages/update-external-packages/package.nix) (overnight, on the flake-lock branch; also by hand) | Runs each ordinary package's `passthru.updateScript` (`nix-update-script`), discovered from `.#packages.x86_64-linux`, so a new package joins by declaring `updateScript`. Any `packages/` changes are committed to the same `update/flake-lock` branch. | Merges overnight through No Mistakes with the flake-lock update; a failing update script stops the merge and escalates. |
| Renovate workflow (`.github/workflows/renovate.yml`, with `renovate.json`, monthly on the first of the month) | Draft pull requests from the locked Renovate, using general patterns in `renovate.json`: container image tags and digests declared in Nix modules, and npm package versions run from Nix modules. Langfuse web and worker keep literal tags and are grouped into one pull request; major versions arrive as separate pull requests. Langfuse's Postgres, Redis, and ClickHouse images are the exception: Renovate proposes no new releases for them (digest rebuilds still arrive). | Review and merge through the usual pipeline; a Langfuse major upgrade is its own pull request to review deliberately. |
| Dependabot (`.github/dependabot.yml`, monthly on the first of the month) | Pull requests bumping GitHub Actions versions in `.github/workflows/`, grouped into one pull request. These are not drafts. | Review and merge through the usual pipeline. |

The four official Hermes plugins (homeassistant, langfuse, advanced-delegation, and google-meet) and the Langfuse Python SDK stay manually reviewed; no automation proposes them. The Neovim 99 plugin and the Hermes agenda plugin are flake inputs, so the weekly `flake.lock` pull request updates them.

## Changing it

| To change | Edit |
| --- | --- |
| The lint checks and other flake checks | [`modules/flake/checks.nix`](../../modules/flake/checks.nix) |
| The formatter (`nix fmt` and the `formatting` check) | [`modules/flake/_treefmt.nix`](../../modules/flake/_treefmt.nix) |
| Ruff's Python lint configuration | [`ruff.toml`](../../ruff.toml) |
| The lint step and host-build gate | [`.no-mistakes.yaml`](../../.no-mistakes.yaml) |
| The host build | [`packages/host-build/package.nix`](../../packages/host-build/package.nix) |
| Candidate boot-order verification | [`modules/observability/runtime-truth.nix`](../../modules/observability/runtime-truth.nix) |
| Shared rule selections | [`checks/playbook.yml`](../../checks/playbook.yml) |
| Lint rules | [`checks/rules`](../../checks/rules) |
| The comment rule in the agents | [`modules/ai/harness/harness.nix`](../../modules/ai/harness/harness.nix) |
| Agent command checks | [`.ratchet/checks.yaml`](../../.ratchet/checks.yaml) |
| PR checks | [`.github/workflows/`](../../.github/workflows) |
| The weekly local package updates | [`packages/update-external-packages/package.nix`](../../packages/update-external-packages/package.nix), [`modules/nix/_nightly-inputs.py`](../../modules/nix/_nightly-inputs.py) |
| The monthly Renovate pull requests | [`.github/workflows/renovate.yml`](../../.github/workflows/renovate.yml), [`renovate.json`](../../renovate.json) |
| Dependabot workflow updates | [`.github/dependabot.yml`](../../.github/dependabot.yml) |
