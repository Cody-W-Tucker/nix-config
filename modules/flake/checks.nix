{ inputs, ... }:
let
  inherit (inputs) self;
  pkgs = import ./_pkgs.nix { inherit inputs; };
  inherit (pkgs) lib;
  inherit (lib) fileset;
  root = ../..;
  source =
    files:
    fileset.toSource {
      inherit root;
      fileset = files;
    };
  run =
    name: src: tools: command:
    pkgs.runCommand "check-${name}" { nativeBuildInputs = tools; } ''
      cd ${src}
      ${command}
      touch $out
    '';
  nixFiles = fileset.fileFilter (file: file.hasExt "nix") root;
  media = fileset.fileFilter (
    file:
    builtins.any file.hasExt [
      "jpg"
      "jpeg"
      "png"
      "gif"
      "webp"
      "svg"
      "ico"
      "pdf"
      "woff"
      "woff2"
      "ttf"
      "otf"
      "lock"
    ]
  ) root;
  lintSource = source (fileset.difference root media);
  docsSource = source ../../docs;
  repoPaths = pkgs.writeText "repo-paths.json" (
    builtins.toJSON (
      map (path: lib.removePrefix "${toString root}/" (toString path)) (
        fileset.toList (fileset.difference root ../../docs)
      )
    )
  );
in
{
  flake.checks.x86_64-linux = {
    formatting = run "formatting" (source nixFiles) [ pkgs.nixfmt pkgs.findutils ] ''
      find . -name '*.nix' -type f -print0 | xargs -0 nixfmt --check
    '';
    statix = run "statix" (source (
      fileset.unions [
        nixFiles
        ../../statix.toml
      ]
    )) [ pkgs.statix ] "statix check --config statix.toml .";
    deadnix = run "deadnix" (source nixFiles) [
      pkgs.deadnix
    ] "deadnix --fail --no-lambda-arg --no-lambda-pattern-names .";
    lint =
      run "lint" lintSource [ pkgs.ast-grep inputs.playbook.packages.x86_64-linux.playbook-lint ]
        ''
          ast-grep test --config checks/sgconfig.yml
          playbook-lint
        '';
    docs =
      run "docs" docsSource
        [
          inputs.playbook.packages.x86_64-linux.playbook-docs
        ]
        ''
          cd "$TMPDIR"
          cp -r ${docsSource}/docs .
          ${pkgs.python3}/bin/python3 - <<'PY'
          import json
          from pathlib import Path

          for name in json.loads(Path("${repoPaths}").read_text()):
              path = Path(name)
              path.parent.mkdir(parents=True, exist_ok=True)
              path.touch()
          PY
          playbook-docs check
        '';
    nightly-inputs = run "nightly-inputs" (source (
      fileset.unions [
        ../../modules/nix/_test-nightly-inputs.py
        ../../modules/nix/_nightly-inputs.py
      ]
    )) [ pkgs.python3 pkgs.git ] "python3 -B modules/nix/_test-nightly-inputs.py -v";
    review-pins = run "review-pins" (source (
      fileset.unions [
        ../../.github/scripts/review-pins.py
        ../../.github/scripts/test_review_pins.py
      ]
    )) [ pkgs.python3 ] "python3 -B .github/scripts/test_review_pins.py -v";
    inherit (pkgs) update-image-pins update-release-pins;
  }
  // inputs.playbook.lib.workaroundProbes self.nixosConfigurations;
}
