{ inputs, flakePkgs, ... }:
let
  inherit (inputs) self;
  pkgs = flakePkgs;
  treefmt = import ./_treefmt.nix { inherit pkgs; };
  docsMaps = import ./_docs-maps.nix { inherit inputs pkgs; };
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
    statix = lint "statix" [ pkgs.statix ] "statix check .";
    deadnix = lint "deadnix" [
      pkgs.deadnix
    ] "deadnix --fail --no-lambda-arg --no-lambda-pattern-names .";
    lint = lint "lint" [ pkgs.ast-grep inputs.playbook.packages.x86_64-linux.playbook-lint ] ''
      playbook-lint
    '';
    docs = lint "docs" [
      inputs.playbook.packages.x86_64-linux.playbook-docs
    ] "playbook-docs check";
    docs-maps = lint "docs-maps" [ docsMaps ] "docs-maps --check";
  }
  // inputs.playbook.lib.workaroundProbes self.nixosConfigurations;
}
