{ den, ... }:
{
  den.aspects.harness.includes = [ den.aspects.hindsight.client ];

  den.aspects.hindsight.client.homeManager =
    {
      config,
      host,
      inputs,
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      hindsight = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.hindsight;

      claudePluginSource = pkgs.fetchFromGitHub {
        owner = "vectorize-io";
        repo = "hindsight";
        tag = "v1.1.0";
        hash = "sha256-0+BuUhlf3mljlo9F9cVLcnOORZhMlK1mFY7Cqem6oYs=";
      };

      endpoints = import ./_endpoints.nix;
      apiUrl =
        if host.localAi then
          "http://127.0.0.1:${toString endpoints.port}"
        else
          "http://${osConfig.codyos.site.hosts.nas.tailscale}:${toString endpoints.tailnetPort}";

      bankMap = {
        "/etc/nixos" = "codyos";
        "${config.home.homeDirectory}/Projects/Cognitive-Assistant" = "cognitive-assistant";
      };

      sharedBank = "cody";

      opencodePlugin = pkgs.replaceVars ./opencode-memory.js {
        inherit apiUrl sharedBank;
        bankMap = builtins.toJSON bankMap;
      };

      claudeSettings = pkgs.writers.writeJSON "hindsight-claude-settings.json" {
        hindsightApiUrl = apiUrl;
        autoRecall = true;
        recallAdditionalBanks = [ sharedBank ];
        autoRetain = true;
        retainMode = "full-session";
        retainEveryNTurns = 1;
        bankMission = "";
        retainToolCalls = false;
        dynamicBankId = true;
        dynamicBankGranularity = [ "project" ];
        directoryBankMap = bankMap;
        enableKnowledgeTools = false;
        upgradeNotice = false;
      };

      recallHook = script: extra: {
        hooks = [
          (
            {
              type = "command";
              command = "${lib.getExe pkgs.python3} \"\${CLAUDE_PLUGIN_ROOT}/scripts/${script}.py\"";
            }
            // extra
          )
        ];
      };

      claudeHooks = pkgs.writers.writeJSON "hindsight-claude-hooks.json" {
        hooks = {
          UserPromptSubmit = [ (recallHook "recall" { timeout = 25; }) ];
          Stop = [
            (recallHook "retain" {
              timeout = 15;
              async = true;
            })
          ];
        };
      };

      claudePlugin = pkgs.runCommand "claude-plugin-hindsight" { nativeBuildInputs = [ pkgs.patch ]; } ''
        cp -R ${claudePluginSource}/hindsight-integrations/claude-code "$out"
        chmod -R u+w "$out"
        # programs.mcp below already registers Hindsight; drop the plugin's local copy
        # and setup wizard so tools and skills are not duplicated.
        rm -rf "$out/.mcp.json" "$out/skills" "$out/tests"
        cp ${claudeSettings} "$out/settings.json"
        cp ${claudeHooks} "$out/hooks/hooks.json"
        # Keep mapped banks consistent across repository subdirectories/worktrees.
        # Remove when upstream directoryBankMap resolves the git root itself.
        patch -d "$out" -p1 < ${./bank-routing.patch}
      '';
    in
    {
      programs.mcp.servers.hindsight.url = "${apiUrl}/mcp/";
      xdg.configFile."opencode/plugins/hindsight.ts".source = opencodePlugin;
      programs.claude-code.plugins.hindsight = claudePlugin;

      codyos.workarounds.hindsight-claude-plugin-pin = {
        reason = "Hindsight ${hindsight.version} replaced the Python hindsight-integrations/claude-code plugin with the npm-built coding-agents package, so claudePlugin copies claude-code from the v1.1.0 tag. Remove after packaging coding-agents and porting bank-routing.patch; no evaluation-time signal shows that port is done.";
        upstream = "https://github.com/vectorize-io/hindsight/tree/main/hindsight-integrations/coding-agents";
        reviewBy = "2027-02-28";
      };
    };
}
