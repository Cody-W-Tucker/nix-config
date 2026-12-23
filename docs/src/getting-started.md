# Building and updating

Ask an agent to make the change. It works on a branch, opens a pull request, and merges it once every check passes, unless the review raises a question for you. Then run `update`. For a small change, ask for it on main instead. The agent commits without pushing, and `update` pushes it.

For a change that splits into pieces, stacked pull requests are the default. You approve the split when you ask for a plan. Each piece is a stack layer on its own branch, started from the layer below it, and ships as its own pull request based on that layer. The agent sends the stack with `project ship --base`, and merges the whole stack with `project finish` once every check passes.

Ask the agent where every piece stands. It shows one overview of each worktree, its branch, stack layer, pending work, who started it, and its open pull request. The overview also shows how many pull request checks are still running.

## Deploy

| Command        | Result                                                                          |
| -------------- | ------------------------------------------------------------------------------- |
| `update`         | Pulls `main`, switches beast, then pushes a local commit if there is one. |
| `update --nas`   | Switches beast, then the NAS over SSH                                           |

`update` refuses when `/etc/nixos` has uncommitted changes or is not on `main`. See [Checks and standards](checks.md). If the switch fails, nothing is pushed. A candidate with a systemd ordering cycle stops the switch before activation. When the switch changes No Mistakes, its daemon restarts on the new version and interrupts any pipeline run in flight. `update --nas` also deploys to the NAS after the push. The NAS step stops if its checkout has uncommitted changes or cannot fast-forward.

## Other commands

| Command    | Use                                                                          |
| ---------- | ---------------------------------------------------------------------------- |
| `upgrade`    | Update all flake inputs and switch this host                                 |
| `gcCleanup`  | Free disk. Deletes every old generation, so there is nothing to roll back to. |

## What runs without you

| When         | What happens                                                                                                                                                                                                                  |
| ------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ~03:00 daily | When the update pull request is open, the NAS builds both hosts from it and validates it with No Mistakes. It merges only the exact validated head. It then builds both hosts from `main`. A merged pull request posts a note to Discord [Inbox](harness.md#inbox). A failure needing attention posts a note with a link to an OpenCode session on the NAS, and that night leaves the pull request unmerged. The next `update` on beast downloads instead of compiling. Log: `journalctl -u nightly-build` on the NAS. |
| 04:00 daily | The NAS switches itself to `main`. It skips the switch when `/etc/nixos` has uncommitted changes or unpushed commits. Log: `journalctl -u nixos-upgrade` on the NAS. |
| Friday       | CI opens a GitHub pull request, `update/flake-lock`, with updated flake inputs. Den follows its upstream `latest` tag, so it updates here through `flake.lock` like every other input. The nightly run above checks out that branch (initially `flake.lock` only), runs [`nix run .#update-external-packages`](../../packages/update-external-packages/package.nix) there — each package's `passthru.updateScript`, committing any `packages/` changes to the same branch — then validates the whole pull request with No Mistakes and merges it. If an update script fails, that night's merge stops and the job escalates. `nix run .#update-external-packages` also works by hand. |
| Monthly, on the first of the month | Separate draft Renovate pull requests propose container images and npm versions (from the general patterns in `renovate.json`): routine updates are grouped into one pull request and major versions get their own. Langfuse's Postgres, Redis, and ClickHouse images are the exception: Renovate proposes no new releases for them (digest rebuilds still arrive). Grouped Dependabot pull requests bump GitHub Actions versions; they are not drafts. These stay outside the overnight merge for your review; see [Checks and standards](checks.md#scheduled-updates). The four official Hermes plugins and the Langfuse Python SDK stay manually reviewed; the Neovim 99 plugin and the Hermes agenda plugin update through the weekly `flake.lock` pull request. |
| Weekly       | Generations older than 7 days are deleted |

## Changing it

| To change | Edit |
| --- | --- |
| The nightly build, switch and update pull request handling | [`modules/nix/nightly-build.nix`](../../modules/nix/nightly-build.nix) |
| Boot-order check before switching, and unresolved-failure markers | [`modules/observability/runtime-truth.nix`](../../modules/observability/runtime-truth.nix) |
| Validating and merging the update pull request | [`modules/nix/_nightly-inputs.py`](../../modules/nix/_nightly-inputs.py) |
| The OpenCode escalation session | [`modules/nix/_nightly-escalate.py`](../../modules/nix/_nightly-escalate.py) |
| Agent delivery routes (single pull request, stacked pull requests, direct to main) | The `playbook` pin in [`flake.nix`](../../flake.nix) |
