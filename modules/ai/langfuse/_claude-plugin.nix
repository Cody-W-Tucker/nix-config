{
  lib,
  src,
  python3,
  runCommand,
  writers,
}:

let
  inherit (lib.trivial.importJSON "${src}/.claude-plugin/plugin.json") version;
  sdk = import ./_sdk.nix;
  pythonEnv = python3.withPackages (ps: [
    (ps.buildPythonPackage {
      inherit (sdk) pname version format;
      src = sdk.src ps.fetchPypi;
      dependencies = ps.langfuse.dependencies ++ [ ps.typing-extensions ];
      pythonImportsCheck = [ "langfuse" ];
    })
  ]);

  hooksJson =
    let
      hook = {
        type = "command";
        command = "${lib.meta.getExe pythonEnv} \"\${CLAUDE_PLUGIN_ROOT}\"/hooks/langfuse_hook.py";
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
