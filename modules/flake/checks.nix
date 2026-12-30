{ inputs, flakePkgs, ... }:
let
  inherit (inputs) self;
  pkgs = flakePkgs;
  treefmt = import ./_treefmt.nix { inherit pkgs; };
  lint =
    name: tools: command:
    pkgs.runCommand "check-${name}" { nativeBuildInputs = tools; } ''
      cd ${self}
      ${command}
      touch $out
    '';
in
{
  flake.checks.x86_64-linux = {
    formatting = treefmt.check self;
    ruff = lint "ruff" [ pkgs.ruff ] "ruff check --no-cache .";
    nib = lint "nib" [ inputs.nib.packages.x86_64-linux.default ] "nib check .";
    lint = lint "lint" [ pkgs.ast-grep inputs.playbook.packages.x86_64-linux.playbook-lint ] ''
      playbook-lint
    '';
    docs = lint "docs" [
      inputs.playbook.packages.x86_64-linux.playbook-docs
    ] "playbook-docs check";
  }
  // inputs.playbook.lib.workaroundProbes self.nixosConfigurations;
}
