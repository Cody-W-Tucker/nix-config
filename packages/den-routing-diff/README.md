# den-routing-diff

Diagnostic step for Kiwari's `turn-check` that reports when Den aspect routing changes for any host defined under `den.hosts.x86_64-linux` (currently beast and nas).

## What it captures

`routing.nix` evaluates the repository flake's Den configuration (`den.hosts.x86_64-linux`) with `den.lib.capture.captureWithPathsWith` across the `nixos` and `homeManager` classes. It keeps contributing entries (`hasClass && !excluded`), formats each as `<host> <aspect-chain>.<name> (<class>)`, and deduplicates and sorts the result.

## When it runs

`modules/flake/packages.nix` registers `pkgs.den-routing-diff` in `inputs.kiwari.lib.turnCheck`'s `steps` list (`nix run .#turn-check`). The agent harness runs `turn-check` at the end of a turn when `.nix` files or `flake.lock` changed; setting `KIWARI_TURN_NIX_CHANGED=0` skips the step. You can also run it directly:

```bash
nix run .#den-routing-diff
```

## State cache

Each checkout stores its last captured routing snapshot at:

```text
${XDG_STATE_HOME:-$HOME/.local/state}/den-routing-diff/<sha256-prefix-of-repo-root>/routing
```

Hashing the repository root keeps worktrees isolated from one another. On the first run for a checkout, `den-routing-diff` seeds the snapshot silently and exits 0.

## Interpreting output

- **No output (exit 0):** Routing is unchanged since the previous snapshot, the snapshot was just seeded, `KIWARI_TURN_NIX_CHANGED=0` skipped evaluation, or the command ran outside a CodyOS checkout.
- **Grouped host diff (exit 0):** Lists `- <aspect> (<class>)` for removed routes and `+ <aspect> (<class>)` for added routes under each affected host. If an unexpected host or aspect appears, use the `den-trace` skill (`.agents/skills/den-trace/SKILL.md`) to inspect the full resolution chain and excluded entries.
- **Evaluation error (exit 1):** Prints `den-routing-diff: cannot evaluate current routing` to stderr and leaves the previous snapshot intact so the next successful run still diffs against the last known good state.
- **Diff error (exit 1):** Prints `den-routing-diff: cannot diff routing snapshots` to stderr when `diff` itself fails (exit status above 1); the previous snapshot also stays intact.
