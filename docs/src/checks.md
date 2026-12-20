# Checks and standards

The repo enforces its standards before merge. The no-mistakes lint step runs `nix flake check`. That run covers the four lint checks, the docs check, the `nightly-inputs` test, the pin-updater tests (`update-image-pins`, `update-release-pins`, and `review-pins`), and the workaround probes. GitHub deploys the book on push to `main`.

## What is checked

| Check | Fails on | Runs in |
| --- | --- | --- |
| `formatting` | Nix not formatted with nixfmt. `nix fmt` corrects it. | `nix flake check` in the no-mistakes lint step |
| `statix`, `deadnix` | Lint warnings, unused bindings | `nix flake check` in the no-mistakes lint step |
| `lint` | Code that breaks a shared rule selected in `checks/playbook.yml` or a CodyOS-specific standard in `checks/rules`. OpenCode, Claude Code, Grok, and Pi show the same error while editing. | `nix flake check` in the no-mistakes lint step |
| `docs` | This book does not build, or links a repo file that does not exist | `nix flake check`, and the docs deploy |
| `nightly-inputs` | The overnight flake-lock merge boundary (validating the exact head, refusing unvalidated merges) regresses | `nix flake check` |
| `update-image-pins`, `update-release-pins`, `review-pins` | A pin updater or the weekly pull-request body builder regresses. These run deterministic tests against mocked network, registry, and Nix boundaries; they do not fetch real releases. | `nix flake check`; building `.#update-image-pins` or `.#update-release-pins` also runs that updater's tests |
| Workaround probes | Upstream no longer breaks without a temporary workaround | `nix flake check` |

GitHub runs no Nix checks on pull requests.

## Agent command checks

Before an agent runs a command in this repo, ratchet blocks host activation, a direct `git push`, and `git commit --no-verify`.
You run `update` after merge; see [Building and updating](getting-started.md).

## Running them

| Command | Use |
| --- | --- |
| `nix flake check` | Run all checks: the four lint checks, `docs`, `nightly-inputs`, the pin-updater tests, and the workaround probes |
| `nix build --no-link .#checks.x86_64-linux.{formatting,statix,deadnix,lint}` | Run only the four lint checks |
| `nix build .#checks.x86_64-linux.<name>` | Run one check, such as `docs`, `nightly-inputs`, or `review-pins` |
| `nix run .#host-build` | Discover and request both host closures and every check in one native build. Nix reuses the check outputs cached from `nix flake check`. Diagnostics appear only if that build fails. |
| `nixos-rebuild build --flake .#<host>` | Build a host without activating it |

The host-build gate submits every host and every check together, discovered from the flake rather than listed by hand. It catches a repair after the lint step that breaks a check. You see no comparison output on success. On failure, it shows what changed in each changed host since the base.

New files must be `git add`ed before Nix sees them.

## Weekly pin and workflow updates

Two weekly automations propose changes as pull requests for you to review; neither merges on its own, and neither is part of the overnight lock-only merge described in [Building and updating](getting-started.md). The overnight run merges only the Friday flake-lock pull request (`update/flake-lock`).

| Automation | Proposes | Review |
| --- | --- | --- |
| `update-release-pins` workflow (`.github/workflows/update-release-pins.yml`, Fridays) | A draft pull request, `update/release-pins`, refreshed by three jobs: container digests (`nix run .#update-image-pins`), release pins and hashes (`nix run .#update-release-pins` for Obsidian, the CRM CLI, and the Hindsight plugin), and the Den flake input in `flake.nix`/`flake.lock`. | Read the draft body, built by `.github/scripts/review-pins.py`: comparison and version-history links for the manually reviewed pins, and a warning when the latest Langfuse release is a new major that the digests deliberately do not pin yet, or when that check itself could not be made. The workflow then runs `nix flake check` on the proposed head. Merge only after that passes and you have reviewed the major-upgrade, Python SDK, and plugin notes. A Langfuse major upgrade is a separate, deliberate change, not part of this pull request. |
| Dependabot (`.github/dependabot.yml`, Fridays) | Pull requests bumping GitHub Actions versions in `.github/workflows/`, grouped into one pull request. | Review and merge through the usual pipeline. A workflow bump can change how the weekly pin pull request itself is built, so check that pull request's validation after merging. |

Running `nix run .#update-image-pins` or `nix run .#update-release-pins` by hand applies the same updates locally; commit the result only as a reviewed change. Installed versions do not change until a proposed pull request is merged.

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
| The weekly pin pull request and its body | [`.github/workflows/update-release-pins.yml`](../../.github/workflows/update-release-pins.yml), [`.github/scripts/review-pins.py`](../../.github/scripts/review-pins.py) |
| Dependabot workflow updates | [`.github/dependabot.yml`](../../.github/dependabot.yml) |
