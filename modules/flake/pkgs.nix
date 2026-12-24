{ inputs, ... }:
{
  _module.args.flakePkgs = import ./_pkgs.nix { inherit inputs; };
}
