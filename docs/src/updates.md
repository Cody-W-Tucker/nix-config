# Updates and repair

The NAS updates itself and prebuilds both hosts overnight; beast changes only when you run `update`. Failed input updates, nightly builds and NAS upgrades start an agent; a service that degrades later is left to ordinary failed-unit monitoring.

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
    repair["Repair session"]
    retry["Immediate retry<br/>verified merged revision"]
    board["Message board"]
    secrets["nixos-secrets repo"]

    pr -->|"merges"| main
    inputs -->|"validates and merges flake updates"| main
    inputs -.->|"failure opens"| repair
    build -.->|"failure opens"| repair
    upgrade -.->|"failure opens, unless the build also failed"| repair
    repair -->|"fix merged and verified as upstream main"| retry
    retry -->|"rebuilds both hosts"| build
    retry -->|"then auto-upgrades"| upgrade
    main -->|"builds one pinned revision"| build
    build -->|"stores closures in"| cache
    cache -->|"feeds prebuilt packages to"| update
    main -->|"fast-forwards"| update
    update -->|"switches"| beast
    update -.->|"--nas pulls and switches"| nas
    main -->|"switches when clean and pushed"| upgrade
    upgrade -->|"switches"| nas
    upgrade -->|"when boot inputs changed, stages the boot and reboots"| nas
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
| NAS auto-upgrade | Switches to `main` at 04:00 when the checkout is clean and pushed; NixOS itself reboots when boot inputs changed, and systemd-boot counts failed boots. A failed upgrade opens a repair session instead of a second generic alert, and nothing checks the switched system or rolls it back, so a service that degrades afterwards surfaces through ordinary failed-unit monitoring. | [nightly-build.nix](../../modules/system/nix/nightly-build.nix), [baseline.nix](../../modules/system/baseline.nix) |
| Repair sessions | Failed input updates go to Kintsugi under the `nightly-inputs` need and start a Pi session on the NAS; a failed nightly build or NAS upgrade starts one under the `nightly-build` need (one session when both failed). It works quietly, posts every run's summary to `repairs`, and asks on the board only when stuck. Once a fix merges, the native build and auto-upgrade retry immediately; a service that degrades later stays with ordinary monitoring. | [nightly-repair.nix](../../modules/system/nix/nightly-repair.nix), [escalate.nix](../../modules/system/monitoring/escalate.nix) |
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

The NAS follows `main` by itself overnight, with no check on the switch itself.

- **What goes in:** `main` after the nightly build, when the checkout is clean and pushed.
- **What comes out:** a switched NAS, rebooting into the new boot when boot inputs changed. If the upgrade itself fails, a repair session opens (with no duplicate generic alert) and, once its fix merges, the native build and auto-upgrade retry immediately. Nothing rolls back; a service that degrades afterwards is ordinary failed-unit monitoring's job, and systemd-boot counts failed boots.
- **What it relies on:** the nightly build finishing first, and a clean, pushed checkout checked before the switch. The previous generation stays in the boot menu.
- **What you can change:** the switch time, in the nightly-build file linked above.

## Repair sessions and escalation

Failed input updates, nightly builds and NAS upgrades are repaired quietly by Pi on the NAS.

- **What goes in:** failed input updates, reported to Kintsugi under the `nightly-inputs` need, with a message and where to look first; and a failed nightly build or NAS upgrade, under the `nightly-build` need — one session if both failed, not two. A service that degrades later is not reported here; ordinary failed-unit monitoring reports it instead (see [Health](health.md#who-hears-about-it)).
- **What comes out:** a quiet board task the agent closes once fixed, with no ping at the start or on success. Once a build or upgrade repair merges, its verified merge revision triggers the native rebuild and auto-upgrade immediately, even outside the 04:00 window. If Pi needs a decision or cannot run, you get a board task instead; a cannot-run task's answer starts no agent. Every run's summary also goes to `repairs`, unpinged; see [Health](health.md#who-hears-about-it).
- **Who uses it:** you, on the board; your answer to a Pi question returns to that session. Alert-driven repairs are covered in [Health](health.md#who-hears-about-it).
- **What it relies on:** Kintsugi and Pi on the NAS, and the board. Pi is told to use the kintsugi-repair skill and verify recovery on the affected host. Pi is also told never to loosen a target or alert to clear a problem.

## Secrets and new machines

A new secret or machine reaches hosts through `main`.

- **What goes in:** secrets pushed to `nixos-secrets`, and a host file with an age recipient.
- **What comes out:** decrypted secrets after each host switches; the NAS picks up the lock overnight, beast on `update`.
- **What it relies on:** the `nixos-secrets` lock in `flake.lock`; a push does nothing until it moves. A new machine needs a one-time GitHub token.
- **What you can change:** add a new machine to nightly builds and editor completion; `new-machine` covers the rest.
