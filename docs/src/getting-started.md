# Building and updating

Tell an agent what you want changed. It works in an isolated worktree, runs review, checks and full host builds, and merges once every check passes unless review asks for your decision.

## Working on the system

For a change that splits into pieces, your agent proposes stacked pull requests that review piece by piece and merge together. Ask where everything stands for one overview of active worktrees, stack layers and open pull requests.

For a small change you want immediately, ask for it directly on `main`. The agent commits without pushing, and `update` pushes after your host switches cleanly.

## Deploy

| Command | Result |
| --- | --- |
| `update` | Pulls `main`, switches beast and pushes a local commit if there is one. |
| `update --nas` | Switches beast, then deploys to the NAS over SSH. |

`update` refuses when `/etc/nixos` has uncommitted changes or is not on `main`. If a switch fails or detects a boot-ordering cycle, nothing is pushed. Updating No Mistakes restarts its background daemon, which interrupts any pipeline run in flight.

## Other commands

| Command | Use |
| --- | --- |
| `upgrade` | Update all flake inputs and switch this host. |
| `gcCleanup` | Free disk by deleting every old generation (leaves nothing to roll back to). |

## What runs without you

| When | What happens |
| --- | --- |
| ~03:00 daily | The NAS validates and merges any open weekly update pull request, then prebuilds both hosts from `main` so your next `update` downloads instead of compiling. Failures post a note to Discord [Inbox](harness.md#memory-browse-and-inbox). |
| 04:00 daily | The NAS switches itself to `main`, skipping automatically if `/etc/nixos` has uncommitted or unpushed work. |
| Friday | CI opens a `flake.lock` update pull request. The overnight NAS run also refreshes external package pins before validating and merging. |
| Monthly | Draft pull requests propose container image, npm and GitHub Actions updates for your review outside the overnight auto-merge. |
| Weekly | Old generations beyond 7 days and unused NAS Docker data are pruned automatically. |

## Secrets and adding a machine

Secrets live in the private `nixos-secrets` repository encrypted with SOPS. You edit and push secrets yourself, then tell your agent to update the lock before you run `update`.

Adding a new machine to CodyOS is handled through the `new-machine` skill.

## How it's built

- [NixOS update commands and flake wiring](../../modules/nix/nix.nix)
- [Nightly build and NAS auto-upgrade](../../modules/nix/nightly-build.nix)
- [Flake checks and host-build gate](../../modules/flake/checks.nix)
- [Secrets module](../../modules/secrets.nix)
- [Boot-order and failure guard](../../modules/observability/runtime-truth.nix)
- [New machine skill](../../.agents/skills/new-machine/SKILL.md)
