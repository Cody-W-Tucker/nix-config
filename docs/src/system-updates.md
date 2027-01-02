# Updates and repair

The NAS updates itself and prebuilds both hosts overnight; beast changes only when you run `update`. Failed input updates follow the package-conflict protocol without a diagnosis, under the `nightly-build` need. A failed nightly build or NAS upgrade is first diagnosed by an agent with no tools; only a package conflict starts a repair agent. A service that degrades later is left to ordinary failed-unit monitoring.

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
    diagnose["Diagnosis<br/>agent with no tools"]
    repair["Repair session"]
    retry["Immediate retry<br/>native rebuild and upgrade"]
    board["Message board"]
    secrets["nixos-secrets repo"]

    pr -->|"merges"| main
    inputs -->|"validates and merges flake updates"| main
    inputs -.->|"failure escalates, no diagnosis"| repair
    build -.->|"failure is diagnosed"| diagnose
    upgrade -.->|"failure is diagnosed, unless the build also failed"| diagnose
    diagnose -->|"package conflict only"| repair
    diagnose -->|"temporary failure is retried"| retry
    diagnose -->|"cause is unclear"| board
    repair -->|"fix merged and verified as upstream main"| retry
    retry -.->|"retry fails"| board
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
    repair -->|"repair is blocked"| board
    repair -->|"posts its summary after<br/>every run, unpinged"| board
    secrets -->|"pinned by flake.lock in"| main
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Update command | `update` fast-forwards `main` and switches beast; `update --nas` also switches the NAS. Both refuse dirty or unpushed checkouts; `gcCleanup` removes all old generations. | [nix.nix](../../modules/system/nix/nix.nix), [update package](../../packages/update/package.nix) |
| Nightly input updates | Updates your own inputs daily and upstream inputs and packages Friday; each change builds both hosts, and a blocked run posts one board task. If a scope finishes nothing for over 30 hours (own) or eight days (upstream), you get an alert and no repair session starts. | [nightly-inputs.nix](../../modules/system/nix/nightly-inputs.nix) |
| Nightly build | Builds both hosts from one `main` revision into a signed binary cache; failure records a marker for `runtime-truth failed`, not Inbox. | [nightly-build.nix](../../modules/system/nix/nightly-build.nix), [binary-cache.nix](../../modules/system/nix/binary-cache.nix) |
| NAS auto-upgrade | Switches to `main` at 04:00 when clean and pushed; NixOS reboots when boot inputs changed, and systemd-boot counts failed boots. A failed upgrade is diagnosed and opens a repair session only for a package conflict, instead of a second generic alert. Nothing checks the switched system or rolls it back, so later degradation surfaces through ordinary monitoring. | [nightly-build.nix](../../modules/system/nix/nightly-build.nix), [hardware-baseline.nix](../../modules/system/hardware-baseline.nix) |
| Repair sessions | Failed inputs follow the protocol without a diagnosis, under the `nightly-build` need. Failed builds and upgrades are diagnosed first; only a package conflict starts a repair agent. Temporary failures are retried. Unclear causes, blocked repairs and failed retries become board questions. A merged fix triggers an immediate native retry. | [nightly-repair.nix](../../modules/system/nix/nightly-repair.nix), [escalate.nix](../../modules/system/monitoring/escalate.nix) |
| Secrets | SOPS-encrypted secrets come from the private `nixos-secrets` flake input. | [secrets.nix](../../modules/system/secrets.nix) |
| Firmware and boot | Installs firmware without reboot for next boot; systemd-boot counts failed boots. | [hardware-baseline.nix](../../modules/system/hardware-baseline.nix) |
| Stated needs and workarounds | Features state what they give you, and every harness gets Kintsugi needs, coverage, repair and workarounds skills. Workarounds carry a review date and removal steps; `kin workarounds` lists them, and a build warns when one is overdue or no longer needed. When the NAS starts a system with a new `flake.lock`, both hosts' probes run, and an unneeded one alerts into a repair session. | [needs.nix](../../modules/system/nix/needs.nix), [kin.nix](../../modules/development/kin.nix), [workarounds.nix](../../modules/system/nix/workarounds.nix) |

## Nightly input updates

Inputs move on their own so both machines stay current.

- **What goes in:** your own project inputs, then upstream inputs and package pins.
- **What comes out:** one validated pull request merged. Failure opens a repair session through the protocol, without a diagnosis. An unfinished branch blocks the next run, posts one board task, not repeated while open. No finish for over 30 hours (own) or eight days (upstream) alerts you only with no reply needed, starting no session; skipped runs do not count, so repeated skips alert too.
- **What it relies on:** the pipeline and host build, and a per-scope last-success record, stamped only by a merged or already-current run. The record is created on first activation, so the clock starts then.
- **What you can change:** which inputs count as your own, by owner in the lock file.

## NAS auto-upgrade

The NAS follows `main` by itself overnight, with no check on the switch itself.

- **What goes in:** `main` after the nightly build, when the checkout is clean and pushed.
- **What comes out:** a switched NAS, rebooting into the new boot when boot inputs changed. If the upgrade fails, it is diagnosed first and a repair session opens only for a package conflict; once a fix merges, the native build and auto-upgrade retry immediately. Nothing rolls back; a service that degrades afterwards is ordinary failed-unit monitoring's job, and systemd-boot counts failed boots.
- **What it relies on:** the nightly build finishing first, and a clean, pushed checkout checked before the switch. The previous generation stays in the boot menu.
- **What you can change:** the switch time, in the nightly-build file linked above.

## Repair sessions and escalation

Failed input updates are repaired quietly by Pi on the NAS; failed builds and upgrades earn a repair agent only when diagnosis finds a package conflict.

- **What goes in:** failed input updates follow the protocol without a diagnosis, under the `nightly-build` need. A failed build or upgrade goes first to a diagnosing Pi agent with no tools, shown the failure evidence — one diagnosis if both failed. Only a package-conflict diagnosis starts a repair agent. Later service degradation is ordinary monitoring's job (see [Health](monitoring.md#who-hears-about-it)).
- **What comes out:** a quiet board task opens for each failure and closes once fixed, with no ping. A temporary failure is retried; a reboot need or unwell service goes to native upgrade and monitoring. An unclear cause, blocked repair or failed retry becomes a board question, and no second repair starts while it is open.
- **How a fix is chosen:** adapt the configuration, move to a fixed upstream version, otherwise add a dated workaround. Never remove, disable or hold back anything; ask Cody when only that would work. A merged workaround without a review date is also asked about.
- **Who uses it:** you, on the board; your answer to a Pi question returns to that session. Alert-driven repairs are covered in [Health](monitoring.md#who-hears-about-it).
- **What it relies on:** Kintsugi, Pi and the board on the NAS. The Kintsugi package-conflict protocol defines the commands, reads and retries the units; the facts it needs are stated in `nightly-repair.nix` and `nightly-inputs.nix`. Pi never loosens a target or alert.
- **What you can change:** overriding the protocol's defaults, in `nightly-repair.nix`; setting a protocol there turns it on.

## Secrets and new machines

A new secret or machine reaches hosts through `main`.

- **What goes in:** secrets pushed to `nixos-secrets`, and a host file with an age recipient.
- **What comes out:** decrypted secrets after each host switches; the NAS picks up the lock overnight, beast on `update`.
- **What it relies on:** the `nixos-secrets` lock in `flake.lock`; a push does nothing until it moves. A new machine needs a one-time GitHub token.
- **What you can change:** add a new machine to nightly builds and editor completion; `new-machine` covers the rest.
