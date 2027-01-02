# update-nix-packages

Updates custom local Nix packages under [`packages/`](../) that declare a non-null `passthru.updateScript` by running `nix-update --flake --use-update-script` against each one.

Run manually with `nix run .#update-nix-packages`, or let `nightly-inputs@upstream` invoke it weekly on Fridays alongside upstream `flake.lock` updates.

## How CodyOS updates dependencies

| Mechanism | What it updates | Schedule / trigger | Lives in |
| --- | --- | --- | --- |
| `nightly-inputs@own` | `Cody-W-Tucker/*` flake inputs in `flake.lock` | Daily at 01:00 | [nightly-inputs.nix](../../modules/system/nix/nightly-inputs.nix) |
| `nightly-inputs@upstream` + `update-nix-packages` | Upstream flake inputs in `flake.lock` and local `packages/*/package.nix` with `passthru.updateScript` | Fridays at 02:00 | [nightly-inputs.nix](../../modules/system/nix/nightly-inputs.nix), [package.nix](package.nix) |
| Renovate | Container images (`image = "<name>:<tag>"`) and versioned scoped npm packages (`"@scope/pkg@x.y.z"`) in `modules/**/*.nix` (draft PRs) | 1st of month + manual | [renovate.yml](../../.github/workflows/renovate.yml), [renovate.json](../../renovate.json) |
| Dependabot | GitHub Actions in `.github/workflows/*.yml` | Monthly | [dependabot.yml](../../.github/dependabot.yml) |
| `nightly-build` & `nixos-upgrade` | Prebuilds both hosts from `main` into the NAS binary cache and switches the NAS (`beast` switches only on manual `update`) | Daily at 03:00 / 04:00 | [nightly-build.nix](../../modules/system/nix/nightly-build.nix) |

See [packages/AGENTS.md](../AGENTS.md) for how to add a new local package with `updateScript`, and [docs/src/system-updates.md](../../docs/src/system-updates.md) for the full update and repair flow.
