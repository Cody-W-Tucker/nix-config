# Updates and repair

The NAS updates itself and prebuilds both hosts overnight; beast changes only when you run `update`. Broken unattended changes start an agent.

```mermaid
flowchart LR
    pr["Pull request<br/>checks build both hosts"]
    main["main"]
    inputs["Nightly input updates"]
    build["Nightly build<br/>both hosts"]
    cache["Signed binary cache on NAS"]
    update["update command on beast"]
    beast["beast"]
    nas["NAS"]
    upgrade["NAS auto-upgrade"]
    health["Upgrade health check<br/>rolls back if broken"]
    repair["Repair session"]
    board["Message board"]
    secrets["nixos-secrets repo"]

    pr -->|"merges"| main
    inputs -->|"validates and merges flake updates"| main
    inputs -.->|"failure opens"| repair
    main -->|"builds one pinned revision"| build
    build -->|"stores closures in"| cache
    cache -->|"feeds prebuilt packages to"| update
    main -->|"fast-forwards"| update
    update -->|"switches"| beast
    update -.->|"--nas pulls and switches"| nas
    main -->|"switches when clean and pushed"| upgrade
    upgrade -->|"switches"| nas
    upgrade -->|"starts"| health
    health -->|"rolls back broken services on"| nas
    upgrade -->|"when boot inputs changed, stages the boot and reboots"| nas
    health -->|"after that reboot, before boot-complete, judges the booted system on"| nas
    health -->|"broken upgrade or healthy rollback starts"| repair
    inputs -.->|"blocked by an unfinished branch,<br/>posts one board task"| board
    inputs -->|"no finished run in 30 hours or eight days,<br/>alerts you only"| board
    repair -->|"opens a quiet board task for failures<br/>and closes it once fixed"| board
    repair -->|"posts its summary after<br/>every run, unpinged"| board
    secrets -->|"pinned by flake.lock in"| main
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Update command | `update` fast-forwards `main` and switches beast; `update --nas` also switches the NAS. Both refuse dirty or unpushed checkouts; `gcCleanup` removes all old generations. | [nix.nix](../../modules/system/nix/nix.nix), [update package](../../packages/update/package.nix) |
| Nightly input updates | Updates your own inputs daily and upstream inputs and packages Friday; each change builds both hosts, and a blocked run posts one board task. If a scope finishes nothing for over 30 hours (own) or eight days (upstream), you get an alert and no repair session starts. | [nightly-inputs.nix](../../modules/system/nix/nightly-inputs.nix), [nightly-repair.nix](../../modules/system/nix/nightly-repair.nix) |
| Nightly build | Builds both hosts from one `main` revision into a signed binary cache; failure records a marker for `runtime-truth failed`, not Inbox. | [nightly-build.nix](../../modules/system/nix/nightly-build.nix), [binary-cache.nix](../../modules/system/nix/binary-cache.nix) |
| NAS auto-upgrade | Switches to `main` at 04:00; NixOS itself reboots when boot inputs changed. Health judges the live switch, or a pending booted system before `boot-complete.target`, and rolls a broken one back. A healthy rollback passes and separately starts repair. | [upgrade-health.nix](../../modules/system/nix/upgrade-health.nix), [nightly-build.nix](../../modules/system/nix/nightly-build.nix) |
| Repair sessions | Failed input updates and broken NAS switches go to Kintsugi under the `upgrade-health` or `nightly-inputs` need. It sends a Pi session on the NAS, which works quietly, posts every run's summary to `repairs`, and asks on the board only when stuck. | [nightly-repair.nix](../../modules/system/nix/nightly-repair.nix), [escalate.nix](../../modules/system/monitoring/escalate.nix) |
| Secrets | SOPS-encrypted secrets come from the private `nixos-secrets` flake input. | [secrets.nix](../../modules/system/secrets.nix) |
| Firmware and boot | Installs firmware without reboot for next boot; systemd-boot counts failed boots. | [baseline.nix](../../modules/system/baseline.nix) |
| Stated needs and workarounds | Features state what they give you. Every harness gets the Kintsugi needs, coverage, repair and workarounds skills. Workarounds carry a review date and removal steps, `kin workarounds` lists them, and a build warns at update time when one is overdue or no longer needed. | [needs.nix](../../modules/system/nix/needs.nix), [workarounds.nix](../../modules/system/nix/workarounds.nix) |

## Nightly input updates

Inputs move on their own so both machines stay current.

- **What goes in:** your own project inputs, then upstream inputs and package pins.
- **What comes out:** one validated pull request, merged when checks pass. Failure opens a repair session. An unfinished branch blocks the next run and posts one board task, not repeated while open. Nothing finishing for over 30 hours (own) or eight days (upstream) alerts you only, starting no session; skipped runs do not count, so repeated skips alert too.
- **What it relies on:** the pipeline and host build, and a per-scope last-success record, stamped only by a merged or already-current run. The record is created on first activation, so the clock starts then.
- **What you can change:** which inputs count as your own, by owner in the lock file.

## NAS auto-upgrade

A broken switch returns the NAS to the previous generation.

- **What goes in:** `main` after the nightly build, when the checkout is clean and pushed.
- **What comes out:** a switched NAS, or a rollback when services fail or activation did not happen; the rolled-back build stays held until `main` changes. If a staged reboot is cancelled, the previous boot default is restored for a next-night retry, and pending blocks another upgrade meanwhile. A failed boot check stages the previous generation and reboots to verify it.
- **What it relies on:** a pre-switch sample of failed services, persisted across a reboot. Native auto-upgrade switches live or stages the next boot; health records a staged profile differing from the running system as pending. The boot check runs before `boot-complete.target` while pending exists, and ordinary boots skip it. A healthy rollback passes and separately starts repair; unknown boots pause without clearing pending.
- **What you can change:** nothing at switch time; manual `update --nas` skips this check.

## Repair sessions and escalation

Unattended nightly failures are repaired quietly by Pi on the NAS.

- **What goes in:** failed input updates and broken NAS switches, reported to Kintsugi under the need they threaten, with a message and where to look first.
- **What comes out:** a quiet board task the agent closes once fixed, with no ping at the start or on success. If Pi needs a decision or cannot run, you get a board task instead; a cannot-run task's answer starts no agent. Every run's summary also goes to `repairs`, unpinged; see [Health](health.md#who-hears-about-it).
- **Who uses it:** you, on the board; your answer to a Pi question returns to that session. Alert-driven repairs are covered in [Health](health.md#who-hears-about-it).
- **What it relies on:** Kintsugi and Pi on the NAS, and the board. Pi is told to use the kintsugi-repair skill and verify recovery on the affected host. Pi is also told never to loosen a target or alert to clear a problem.

## Secrets and new machines

A new secret or machine reaches hosts through `main`.

- **What goes in:** secrets pushed to `nixos-secrets`, and a host file with an age recipient.
- **What comes out:** decrypted secrets after each host switches; the NAS picks up the lock overnight, beast on `update`.
- **What it relies on:** the `nixos-secrets` lock in `flake.lock`; a push does nothing until it moves. A new machine needs a one-time GitHub token.
- **What you can change:** add a new machine to nightly builds and editor completion; `new-machine` covers the rest.
