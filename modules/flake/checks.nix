{ inputs, ... }:
let
  inherit (inputs) self;
  pkgs = import ./_pkgs.nix { inherit inputs; };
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
    statix = lint "statix" [ pkgs.statix ] "statix check --config statix.toml .";
    deadnix = lint "deadnix" [
      pkgs.deadnix
    ] "deadnix --fail --no-lambda-arg --no-lambda-pattern-names .";
    lint = lint "lint" [ pkgs.ast-grep inputs.playbook.packages.x86_64-linux.playbook-lint ] ''
      ast-grep test --config checks/sgconfig.yml
      playbook-lint
    '';
    docs = lint "docs" [
      inputs.playbook.packages.x86_64-linux.playbook-docs
    ] "playbook-docs check";
    nightly-inputs = lint "nightly-inputs" [
      pkgs.python3
      pkgs.git
    ] "python3 -B modules/nix/_test-nightly-inputs.py";
  }
  // inputs.playbook.lib.workaroundProbes self.nixosConfigurations;
}
