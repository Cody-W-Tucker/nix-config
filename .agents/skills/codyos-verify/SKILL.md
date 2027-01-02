---
name: codyos-verify
description: Check a CodyOS change by hand where turn-check and the No Mistakes pipeline cannot see, with the smallest check that answers the question. Use when testing a change, in the pipeline's test step, or when a claim about what a host ends up with, pulls in or does needs evidence.
---

# Verify a CodyOS change

The checks that run on their own already cover formatting, lint, evaluation and every host closure: turn-check when a turn ends, and the pipeline's lint step (`nix flake check --no-build` and `nix run .#host-build`) on every pull request into `main`. Do not run a host build yourself, and never activate anything (`nixos-rebuild switch`, `test`, `boot`, `update`, or a Home Manager `activate` script).

Check by hand only what those cannot see:

- **The value a host ends up with:** `kiwari eval --json .#nixosConfigurations.<host>.config.<option>` on each affected host; fall back to `nix eval` with the same arguments if it fails. Search finds where a value is defined; evaluation decides what the host gets.
- **What a change pulls into a closure** (wiring, a new service, a flake input): the `kiwari-nix` skill (derivation and closure audit).
- **Why routing changed:** the `den-trace` skill.
- **Why evaluation is slow or memory-heavy:** the `kiwari-nix` skill (evaluation performance).
- **A package, script or generated file:** build it, for example `nix build --no-link .#<name>`, and run it.
- **Behavior:** claims about hardware, services, secrets or networking need evidence from the affected host. A change whose failure only shows when it runs or is used goes through the `lab-bench` skill.

If automated checks already establish the change (for example prose, formatting, renames, or pure refactors covered by evaluation, checks and host builds), do not invent manual checks: explain why automated coverage is sufficient and finish immediately (returning `no-surface` in the pipeline's `test` step).

Report what you ran, what it showed, and what you could not verify.
