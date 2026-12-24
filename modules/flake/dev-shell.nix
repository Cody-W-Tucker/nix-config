{ inputs, flakePkgs, ... }:
let
  pkgs = flakePkgs;
  playbook = inputs.playbook.packages.x86_64-linux;
in
{
  flake.devShells.x86_64-linux.default = pkgs.mkShellNoCC {
    packages = [
      playbook.playbook-tools
      pkgs.nix-diff
      pkgs.nvd
    ];
    shellHook = ''
      ${playbook.playbook-open}/bin/playbook-open nix bash javascript python lua
    '';
  };
}
