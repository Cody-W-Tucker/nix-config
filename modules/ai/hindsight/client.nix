{ den, ... }:
{
  den.aspects.harness.includes = [ den.aspects.hindsight.client ];

  den.aspects.hindsight.client.homeManager =
    {
      config,
      host,
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      codingAgents = pkgs.fetchzip {
        url = "https://registry.npmjs.org/@vectorize-io/hindsight-coding-agents/-/hindsight-coding-agents-0.9.1.tgz";
        hash = "sha256-jW5XsWAiIcUckEw0PVrs1ESEDOENQjjLCklM9L5PyRE=";
      };

      endpoints = import ./_endpoints.nix;
      apiUrl =
        if host.localAi then
          "http://127.0.0.1:${toString endpoints.port}"
        else
          "http://${osConfig.codyos.site.hosts.nas.tailscale}:${toString endpoints.tailnetPort}";

      hook = entry: timeout: {
        hooks = [
          {
            type = "command";
            command = "${lib.getExe pkgs.nodejs} ${codingAgents}/dist/${entry}.js";
            inherit timeout;
          }
        ];
      };

      claudePlugin = pkgs.linkFarm "claude-plugin-hindsight" {
        ".claude-plugin/plugin.json" = pkgs.writers.writeJSON "plugin.json" {
          name = "hindsight";
          inherit (lib.importJSON "${codingAgents}/package.json") version;
          description = "Hindsight auto-recall and auto-retain through @vectorize-io/hindsight-coding-agents.";
          author.name = "codyos";
        };
        "hooks/hooks.json" = pkgs.writers.writeJSON "hooks.json" {
          hooks = {
            SessionStart = [ (hook "claude-sessionstart-hook" 30) ];
            UserPromptSubmit = [ (hook "claude-hook" 30) ];
            Stop = [ (hook "claude-stop-hook" 60) ];
          };
        };
      };
    in
    {
      home.file.".hindsight/coding-agent.json".source = pkgs.writers.writeJSON "coding-agent.json" {
        serverMode = "self-hosted";
        inherit apiUrl;
        dynamicBankId = true;
        bankIdTemplate = "{gitProject}";
        mapPathToBank = {
          "/etc/nixos" = "codyos";
          "${config.home.homeDirectory}/Projects/Cognitive-Assistant" = "cognitive-assistant";
        };
        banks = lib.optionalAttrs host.localAi {
          codyos = {
            manageBankConfig = true;
            autoSeed = true;
            codebaseSurvey = true;
            gitIngest = "message";
          };
        };
        autoInject = "recall";
        autoInjectEveryTurns = 1;
        manageBankConfig = false;
        autoSeed = false;
        codebaseSurvey = false;
        gitIngest = "none";
        writeTools = false;
        autoUpdate = false;
      };

      programs.mcp.servers.hindsight.url = "${apiUrl}/mcp/";
      xdg.configFile."opencode/plugins/hindsight".source = codingAgents;
      programs.claude-code.plugins.hindsight = claudePlugin;
    };
}
