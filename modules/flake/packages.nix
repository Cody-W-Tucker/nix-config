{ inputs, ... }:
let
  pkgs = import ./_pkgs.nix { inherit inputs; };
in
{
  flake = {
    overlays.default = import ./_overlay.nix { inherit inputs; };
    formatter.x86_64-linux = import ./_treefmt.nix { inherit pkgs; };
    packages.x86_64-linux =
      builtins.mapAttrs (name: _: pkgs.${name}) (
        pkgs.lib.filterAttrs (_: type: type == "directory") (builtins.readDir ../../packages)
      )
      // {
        turn-check = inputs.playbook.lib.turnCheck {
          inherit pkgs;
          steps = [ pkgs.den-routing ];
        };
      };
  };
}
