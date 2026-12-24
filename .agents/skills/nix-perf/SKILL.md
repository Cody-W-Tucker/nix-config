---
name: nix-perf
description: Profile, compare and lint CodyOS Nix evaluation with nixperf. Use when a host, flake output or `nix flake check` is slow to evaluate or uses too much memory, or when asked to measure whether a change makes evaluation faster or lighter.
---

# Nix evaluation performance

`nixperf` profiles a Nix evaluation, compares two profiles, and lints Nix files for patterns that are slow to evaluate.
It runs on demand from its upstream flake. No check or pipeline step runs it, and its findings never block a change.

Run it from the repository root:

```sh
nix run github:ryantm/nixperf/1cd5983ed6671c1a2b07bdea0cddba7c134cecb0 -- <command> [flags]
```

Below, `nixperf` stands for that command, and `$scratch` for a scratch directory outside the repository.
The pin is the revision tested on this repository; move it deliberately, since rule IDs and report fields still change upstream.

## Measure, change, compare

1. Profile the slow output before any change. Profiles disable the eval cache, so each run evaluates from scratch; one `nas` run takes about 30 seconds and 3 GiB.

   ```sh
   nixperf profile -runs 3 -json-out "$scratch/before.json" -out "$scratch/before.md" .#nixosConfigurations.nas.config.system.build.toplevel.drvPath -- --raw
   ```

2. Read the report: wall time, peak memory, the runtime anomalies (`RT001` and up), and the hotspots.
3. Make one change, or try it without editing through `-- --raw --override-input <input>/nixpkgs nixpkgs`.
4. Profile again with the same flags into `after.json`, then compare:

   ```sh
   nixperf compare "$scratch/before.json" "$scratch/after.json"
   ```

5. Keep the change only when eval CPU time or peak memory drops by more than the run-to-run spread. Report both numbers and how many runs each side had.

## Reading the report

- Wall time from a single run varies by 15% or more, and fetching inputs adds to it. Judge by the median of `-runs 3` or more and by eval CPU time.
- A user-code hotspot on `lib.getExe pkg` or a package reference is where that package is first evaluated, not slow code here. Look for repeated work instead: several Nixpkgs instances, repeated `import`, or one upstream flake dominating the samples.
- Time spent inside an upstream flake, such as `hermes-agent`'s source filtering, belongs upstream. Report it rather than patching around it.
- In `compare`, the same nixpkgs frame can appear twice under different labels, once as `<source>` and once as its release URL. Ignore those paired hotspot shifts and read the metric table.
- `nixperf optimize` profiles and lints together, and links static findings to measured hotspots.

## Lint

```sh
nixperf lint -fail-on none -exclude .agents -exclude .backpass -exclude .claude .
```

- Treat findings as leads to measure, not fixes to apply. Most rules concern module code that runs once per evaluation and changes nothing measurable.
- `PERF078` (a flake input that locks its own `nixpkgs`) is the finding most likely to matter. Sharing Nixpkgs with `llm-agents` and `horae` through `.follows` saved about 170 MiB of peak memory and no CPU time on `nas`, and it changes the Nixpkgs those inputs build against and can lose their binary cache. Measure it, let the host build gate run, and let Cody decide.
- `PERF014` flags a flake's single per-system `import nixpkgs { ... }` as repeated; that is a false positive.
- Do not run `lint -fix` across the repository, and do not add `# nixperf: ignore` comments. Change code only for a finding that a profile shows matters.
- `nixperf rules <ID>` explains a rule.
