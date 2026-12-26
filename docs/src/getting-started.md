# Building and updating

Tell an agent what you want changed. It works in an isolated worktree and runs review and checks. Parts of a larger goal merge into a sprint branch without full host builds. A pull request into `main` builds every host locally before it merges, unless review asks for your decision.

## Commands

| Command | Result |
| --- | --- |
| `update` | Fast-forwards `main` and switches this host. |
| `update --nas` | Switches beast, then deploys to the NAS over SSH. |
| `gcCleanup` | Frees disk by deleting every old generation (leaves nothing to roll back to). |

`update` refuses, before switching, when `/etc/nixos` has uncommitted changes, is not on `main`, or has commits that are not on GitHub's `main`. It lists those commits and tells you to ship them as a pull request first. The same checks run on the NAS for `update --nas`. Updating No Mistakes restarts its background daemon, which interrupts any pipeline run in flight.

## What runs without you

| When | What happens |
| --- | --- |
| ~03:00 daily | The NAS prebuilds both hosts from `main` so your next `update` downloads instead of compiling. Ordinary nightly host-build failures instead record a marker visible via `runtime-truth failed`. |
| 04:00 daily | The NAS switches itself to `main`, skipping automatically if `/etc/nixos` has uncommitted or unpushed work. |
| Daily 01:00 | The NAS updates inputs from your own projects, validates by building both hosts, and merges that night. Your project changes reach the NAS the same night without you merging or running `update`. |
| Friday 02:00 | The NAS updates the upstream flake inputs and external package pins, validates by building both hosts, and merges that night. |
| Monthly | Draft pull requests propose container image, npm and GitHub Actions updates for your review outside the overnight auto-merge. |
| Weekly | Old generations beyond 7 days and unused NAS Docker data are pruned automatically. |

Successful input updates stay silent. If an update fails or times out, it posts to Discord [Inbox](harness.md#memory-browse-and-inbox) with an OpenCode repair-session link. If an earlier update of the same kind stays unfinished, the NAS skips the next run of that kind and sends an Inbox reminder instead of stacking a second update.

After the 04:00 switch, the NAS checks system and user services. A service already failing before the switch does not trigger a rollback. If a service is newly failing or the new version did not activate, the NAS rolls back to the previous generation. It opens a repair session and posts its link to the Discord [Inbox](harness.md#memory-browse-and-inbox). Rollback cannot undo a database change a service made before it, so the repair session stops and asks before touching data. The rolled-back version stays held until `main` builds something different. If the upgrade fails before switching, the NAS stays on its current version and posts to the Inbox instead. The check covers only unattended upgrades, not a switch you run yourself.

## Secrets and adding a machine

Secrets live in the private `nixos-secrets` repository encrypted with SOPS. You edit and push secrets yourself, then tell your agent to update the lock. The NAS picks the new lock up overnight; beast gets it when you run `update`.

Adding a new machine to CodyOS is handled through the `new-machine` skill.

## How it's built

- [NixOS update commands and flake wiring](../../modules/nix/nix.nix)
- [Nightly build and NAS auto-upgrade](../../modules/nix/nightly-build.nix)
- [Flake checks](../../modules/flake/checks.nix)
- [Secrets module](../../modules/secrets.nix)
- [Post-upgrade health check and rollback](../../modules/nix/upgrade-health.nix)
- [New machine skill](../../.agents/skills/new-machine/SKILL.md)
