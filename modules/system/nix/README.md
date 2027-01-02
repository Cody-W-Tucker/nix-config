# Nix & Updates

Nix daemon configuration, NAS binary cache, automated nightly input updates, builds, repair, needs, and workarounds. See [the Updates and repair book page](../../../docs/src/system-updates.md).

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/kintsugi](https://github.com/Cody-W-Tucker/kintsugi) | Deriving `needs` from Den aspects, tracking `workarounds`, and `package-conflict` repair | [needs.nix](needs.nix), [workarounds.nix](workarounds.nix), [nightly-repair.nix](nightly-repair.nix) |

## Files here

| File | Purpose |
| --- | --- |
| [nix.nix](nix.nix) | Nix settings, substituters, GC, and `system-updates` aspect |
| [binary-cache.nix](binary-cache.nix) | Harmonia binary cache on `nas` and cache consumer setup on `beast` |
| [nightly-build.nix](nightly-build.nix) | Nightly prebuild of both hosts into the NAS cache and `nixos-upgrade` on `nas` |
| [nightly-inputs.nix](nightly-inputs.nix) | Automated `flake.lock` and local package PRs (`nightly-inputs@own` and `@upstream`) |
| [nightly-repair.nix](nightly-repair.nix) | `package-conflict` Kintsugi protocol for broken nightly builds/upgrades |
| [needs.nix](needs.nix) | Maps Den `meta.need` declarations into Kintsugi `needs` |
| [workarounds.nix](workarounds.nix) | Wires `kintsugi.workarounds` with `inputs.self.lastModifiedDate` |
