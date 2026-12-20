{
  lib,
  src,
  fetchPypi,
  python3,
  runCommand,
  writers,
}:

let
  inherit (lib.importJSON "${src}/.claude-plugin/plugin.json") version;
  python = python3.override {
    self = python;
    packageOverrides = _: prev: {
      langfuse = prev.langfuse.overridePythonAttrs (old: rec {
        version = "4.15.2";
        src = fetchPypi {
          pname = "langfuse";
          inherit version;
          hash = "sha256-f4GPOMwi2rqI/c7GLSrdzuThjRr0Upl4ttB1AehraUY=";
        };
        build-system = [ prev.uv-build ];
        postPatch = (old.postPatch or "") + ''
          substituteInPlace pyproject.toml \
            --replace-fail 'uv_build>=0.11.2,<0.12.0' 'uv_build>=0.11.2'
        '';
        dependencies = old.dependencies ++ [ prev.typing-extensions ];
        doCheck = false;
      });
    };
  };

  pythonEnv = python.withPackages (ps: [ ps.langfuse ]);

  hooksJson =
    let
      hook = {
        type = "command";
        command = "${lib.getExe pythonEnv} \"\${CLAUDE_PLUGIN_ROOT}\"/hooks/langfuse_hook.py";
      };
    in
    writers.writeJSON "hooks.json" {
      hooks = {
        Stop = [ { hooks = [ hook ]; } ];
        SessionEnd = [ { hooks = [ hook ]; } ];
      };
    };
in
runCommand "claude-code-langfuse-observability-${version}"
  { passthru = { inherit pythonEnv src; }; }
  ''
    mkdir -p "$out/hooks"
    cp -R ${src}/.claude-plugin "$out/"
    cp ${src}/LICENSE ${src}/README.md "$out/"
    cp ${src}/hooks/langfuse_hook.py "$out/hooks/"
    cp ${hooksJson} "$out/hooks/hooks.json"
  ''
