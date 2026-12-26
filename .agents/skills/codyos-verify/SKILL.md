---
name: codyos-verify
description: Check a CodyOS change by hand where turn-check and the No Mistakes pipeline cannot see, with the smallest check that answers the question. Use when testing a change, in the pipeline's test step, or when a claim about what a host ends up with, pulls in or does needs evidence.
---

# Verify a CodyOS change

The checks that run on their own already cover formatting, lint, evaluation and every host closure: turn-check when a turn ends, and `nix flake check` plus the `host-build` gate in the pipeline. Before you ship a change for the person, run `nix fmt && nix flake check` and commit the fixes, so the pipeline's lint step does not hold the run up; a pipeline step leaves both to the lint step. Do not run a host build yourself, and never activate anything (`nixos-rebuild switch`, `test`, `boot`, `update`, or a Home Manager `activate` script).

Check by hand only what those cannot see:

- **The value a host ends up with:** `nix eval --json .#nixosConfigurations.<host>.config.<option>` on each affected host. Search finds where a value is defined; evaluation decides what the host gets.
- **What a change pulls into a closure** (wiring, a new service, a flake input): the `nix-diff-audit` skill.
- **Why routing changed:** the `den-trace` skill.
- **Why evaluation is slow or memory-heavy:** the `nix-perf` skill.
- **A package, script or generated file:** build it, for example `nix build --no-link .#<name>`, and run it.
- **Behavior:** claims about hardware, services, secrets or networking need evidence from the affected host. A change whose failure only shows when it runs or is used goes through the `lab-bench` skill.

A prose-only change needs only a diff review.

Report what you ran, what it showed, and what you could not verify.
