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
    lint = lint "lint" [ pkgs.ast-grep ] "ast-grep test && ast-grep scan .";
    docs = lint "docs" [ pkgs.mdbook pkgs.jq ] ''mdbook build docs --dest-dir "$TMPDIR/book"'';
  };
}
