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
    lint = lint "lint" [ pkgs.ast-grep inputs.playbook.packages.x86_64-linux.playbook-lint ] ''
      ast-grep test --config checks/sgconfig.yml
      playbook-lint
    '';
    egress-parse = pkgs.runCommand "check-egress-parse" { nativeBuildInputs = [ pkgs.luajit ]; } ''
      luajit ${../observability/_egress-parse-test/run.lua} \
        ${../observability/_egress-parse.lua} \
        ${../observability/_egress-parse-test/cases.lua}
      touch $out
    '';
    speech-history = pkgs.runCommand "check-speech-history" { nativeBuildInputs = [ pkgs.python3 ]; } ''
      python3 -I ${../ai/llama-swap/_speech-history-test/test_speech_history.py} \
        ${../ai/llama-swap/speech-history.py}
      touch $out
    '';
    docs = lint "docs" [
      inputs.playbook.packages.x86_64-linux.playbook-docs
    ] "playbook-docs check";
  };
}
