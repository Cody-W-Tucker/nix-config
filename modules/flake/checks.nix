{ inputs, ... }:
let
  inherit (inputs) self;
  pkgs = import ./_pkgs.nix { inherit inputs; };
  lint =
    name: tools: command:
    pkgs.runCommand "check-${name}" { nativeBuildInputs = tools; } ''
      cd ${self}
      ${command}
      touch $out
    '';
in
{
  _module.args.codyosLint = pkgs.linkFarm "lint" {
    formatting = lint "formatting" [ pkgs.nixfmt pkgs.findutils ] ''
      find . -name '*.nix' -type f -print0 | xargs -0 nixfmt --check
    '';
    statix = lint "statix" [ pkgs.statix ] "statix check --config statix.toml .";
    deadnix = lint "deadnix" [
      pkgs.deadnix
    ] "deadnix --fail --no-lambda-arg --no-lambda-pattern-names .";
    lint = lint "lint" [ pkgs.ast-grep inputs.playbook.packages.x86_64-linux.playbook-lint ] ''
      ast-grep test --config checks/sgconfig.yml
      playbook-lint
    '';
  };
  flake.checks.x86_64-linux = {
    docs = lint "docs" [
      inputs.playbook.packages.x86_64-linux.playbook-docs
    ] "playbook-docs check";
  }
  // inputs.playbook.lib.workaroundProbes self.nixosConfigurations;
}
