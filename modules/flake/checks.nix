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
  flake.checks.x86_64-linux = {
    formatting = lint "formatting" [ pkgs.nixfmt pkgs.findutils ] ''
      find . -name '*.nix' -type f -print0 | xargs -0 nixfmt --check
    '';
    statix = lint "statix" [ pkgs.statix ] "statix check --config statix.toml .";
    deadnix = lint "deadnix" [
      pkgs.deadnix
    ] "deadnix --fail --no-lambda-arg --no-lambda-pattern-names .";
    lint = lint "lint" [ pkgs.ast-grep pkgs.gnugrep ] ''
      ast-grep test --config checks/sgconfig.yml
      ast-grep scan --config checks/sgconfig.yml .
      if grep -rnE --include='*.nix' --exclude-dir=.agents '(#|/\*)[[:space:]]*ast-grep-ignore' .; then
        echo "checks/rules cannot be suppressed: remove the ast-grep-ignore directive and fix the code it hides." >&2
        exit 1
      fi
    '';
    docs = lint "docs" [
      inputs.dev-templates.packages.x86_64-linux.playbook-docs
    ] "playbook-docs check";
  };
}
