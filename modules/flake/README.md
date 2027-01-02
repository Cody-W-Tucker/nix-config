# Flake

Flake-level outputs: packages, dev shell, checks, formatting, and the shared pkgs overlay wired from [flake.nix](../../flake.nix).

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/kiwari](https://github.com/Cody-W-Tucker/kiwari) | `turn-check`, `kiwari lint`, `kiwari docs check`, and dev-shell baseline tools | [checks.nix](checks.nix), [packages.nix](packages.nix), [dev-shell.nix](dev-shell.nix) |
| [Cody-W-Tucker/kintsugi](https://github.com/Cody-W-Tucker/kintsugi) | `kin` CLI in the default dev shell | [dev-shell.nix](dev-shell.nix) |
| [Cody-W-Tucker/laya-nix](https://github.com/Cody-W-Tucker/laya-nix) | Exposed as `laya-nix-src` in the pkgs overlay for `laya-vega` | [_overlay.nix](_overlay.nix) |
| [denful/den](https://github.com/denful/den) | Aspect-based NixOS/Home Manager flake module system | [flake.nix](../../flake.nix) |
| [vic/import-tree](https://github.com/vic/import-tree) | Automatic discovery of non-`_` `.nix` modules under `modules/` | [flake.nix](../../flake.nix) |
| [manic-systems/nib](https://github.com/manic-systems/nib) | Nix flake check (`checks.x86_64-linux.nib`) | [checks.nix](checks.nix) |

## Files here

| File | Purpose |
| --- | --- |
| [checks.nix](checks.nix) | Defines `checks.x86_64-linux` (`formatting`, `ruff`, `nib`, `lint`, `docs`) |
| [packages.nix](packages.nix) | Exposes local `packages/` and `turn-check` as flake outputs and registers `formatter` |
| [dev-shell.nix](dev-shell.nix) | Default `nix develop` shell (`kiwari.tools`, `kin`, `nix-diff`, `nvd`) |
| [pkgs.nix](pkgs.nix) | Instantiates `flakePkgs` from `nixpkgs-unstable` with the repo overlay |
| [_overlay.nix](_overlay.nix) | Auto-discovers `../../packages` via `packagesFromDirectoryRecursive` and provides `unstable` |
| [_treefmt.nix](_treefmt.nix) | Treefmt configuration (`nixfmt`, `ruff format`, `shfmt`, `prettier`, etc.) |
