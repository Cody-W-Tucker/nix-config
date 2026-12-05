{
  config,
  pkgs,
  inputs,
  ...
}:
let
  python = config.services.hermes-agent.package.python;
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  hindsightClient = llmAgents.hindsight-client.override { python3 = python; };
  hindsightPlugin = pkgs.runCommand "hermes-plugin-hindsight" { } ''
    cp -R ${llmAgents.hindsight.src}/hindsight-integrations/hermes "$out"
  '';
  hindsightPython = python.pkgs.toPythonModule (
    pkgs.runCommand "hermes-hindsight-python"
      {
        pname = "hermes-hindsight-python";
        inherit (hindsightClient) version;
      }
      ''
        mkdir -p "$out/${python.sitePackages}"
        cp -R "${hindsightClient}/${python.sitePackages}/." "$out/${python.sitePackages}/"
      ''
  );
in
{
  services.hermes-agent = {
    extraPythonPackages = [ hindsightPython ];
    hermesHomeFiles."hindsight/config.json" = builtins.toJSON {
      mode = "local_external";
      api_url = "http://127.0.0.1:8888";
      bank_id = "cody";
      auto_retain = true;
      auto_recall = true;
      memory_mode = "hybrid";
    };
  };

  systemd.services.hermes-agent.preStart = ''
    ln -sfn ${hindsightPlugin} ${config.services.hermes-agent.stateDir}/.hermes/plugins/hindsight
  '';
  codyos.hermes-agent.egress.loopbackPorts = [ 8888 ];
}
