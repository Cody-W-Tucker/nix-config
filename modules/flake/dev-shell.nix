{ inputs, ... }:
let
  pkgs = import ./_pkgs.nix { inherit inputs; };
  playbook = inputs.playbook.packages.x86_64-linux;
in
{
  flake.devShells.x86_64-linux.default = pkgs.mkShellNoCC {
    packages = [
      playbook.playbook-lint
      playbook.playbook-lsp
      pkgs.jq
      pkgs.nix-diff
      pkgs.nodejs
      pkgs.nvd
      pkgs.python3
    ];
    shellHook = ''
      ${playbook.playbook-skills}/bin/playbook-skills
      ${playbook.playbook-rules}/bin/playbook-rules init nix bash javascript python lua
    '';
  };
}
