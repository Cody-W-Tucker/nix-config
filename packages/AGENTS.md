# Local packages

- Add a lowercase kebab-case directory with a single `package.nix` that is a `callPackage` function. Keep patches and lock files beside it. The shared overlay in `modules/flake/_overlay.nix` discovers it automatically; check for collisions with nixpkgs names.
- Use `pkgs.<name>` in consumers, and name other packages as function arguments.
- From the worktree root, build with `nix build --no-link .#<name>`. For a NAS consumer also build `nix build --no-link .#nixosConfigurations.nas.pkgs.<name>` here.
- Use the [packaging skill](../.agents/skills/nix-packaging/SKILL.md) for ecosystem-specific recipes.
