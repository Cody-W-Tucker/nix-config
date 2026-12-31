{ inputs, flakePkgs, ... }:
let
  pkgs = flakePkgs;
  kiwari = inputs.kiwari.packages.x86_64-linux;
in
{
  flake.devShells.x86_64-linux.default = pkgs.mkShellNoCC {
    packages = [
      kiwari.tools
      inputs.kintsugi.packages.x86_64-linux.kin
      pkgs.nix-diff
      pkgs.nvd
    ];
    shellHook = ''
      ${kiwari.kiwari}/bin/kiwari open nix bash javascript python lua
    '';
  };
}
