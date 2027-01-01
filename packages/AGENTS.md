# Local packages

- Add a lowercase kebab-case directory with a single `package.nix` that is a `callPackage` function. Keep patches and lock files beside it. The shared overlay in `modules/flake/_overlay.nix` discovers it automatically; check for collisions with nixpkgs names.
- Use `pkgs.<name>` in consumers, and name other packages as function arguments. Do not use `self.packages.${system}.<name>` or `callPackage` in modules: both bypass the host's nixpkgs and build a second copy.
- From the worktree root, build with `nix build --no-link .#<name>`. For a NAS consumer also build `nix build --no-link .#nixosConfigurations.nas.pkgs.<name>` here.
- Use the `kiwari-nix` skill for packaging workflows and ecosystem recipes.

## Adding external software

Take the first row that fits. Each one keeps itself up to date, so adding a dependency never means editing an updater.

| It is | Do this | Updated by |
| --- | --- | --- |
| In nixpkgs | Use `pkgs.<name>` | The weekly `flake.lock` pull request |
| A Git repository used as it is | Flake input with `flake = false`, read as `inputs.<name>` | The weekly `flake.lock` pull request |
| A release download, or anything that needs building | `packages/<name>/package.nix` with `passthru.updateScript = nix-update-script { };` | `nix run .#update-nix-packages`, in the weekly pull request |
| A container image | `image = "<name>:<tag>"` in the service's module, with a literal tag | A Renovate pull request for Cody to review |
| A versioned scoped npm package | `"@<scope>/<name>@<x.y.z>"` in the service's module | A Renovate pull request for Cody to review |

- Copy `obsidian-linter` for a single download. For hashes beyond `src`, expose each fetch as an attribute and pass `--custom-dep=<attribute>` in `extraArgs`, as `obsidian-git` and `crm-cli` do.
- Keep the version and hash in `package.nix`, not in a JSON file beside it.
- AI model files stay pinned to an exact revision: a new model is a choice, not an update.

## When the standard route does not work

A pin, patch or override is a temporary workaround, not another way to add software.

- Declare it with the `kintsugi-workarounds` skill in the same change, changing as little of the standard route as possible.
- Write `undo` as the edit that returns the software to its row in the table above.
- Give it an `obsolete` predicate or a `probe` whenever a reliable signal exists: a build warns from the predicate, and `kin workarounds --test` runs the probe.
- When a build warns that it is obsolete, remove it and go back to the standard route in that change. Do not move the review date of a workaround that is no longer needed.
