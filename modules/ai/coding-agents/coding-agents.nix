{ den, ... }:
{
  den.aspects.coding-agents = {
    workstation.includes = [ den.aspects.coding-agents ];
    server.includes = [ den.aspects.coding-agents ];

    provides.to-users.homeManager =
      {
        host,
        inputs,
        osConfig,
        pkgs,
        ...
      }:
      let
        llmPkgs = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
        promptsPkgs = inputs.prompts.packages.${pkgs.stdenv.hostPlatform.system};
        prompts = inputs.prompts.lib.context;
      in
      {
        imports = [
          (inputs.cognitive-assistant.lib.harness.experiment "${osConfig.codyos.site.user.home}/Projects/prompts")
        ];

        kintsugi.needs = {
          harness.experience = "Coding agents work on my system and my projects with me.";
          agents-anywhere = {
            experience = "I code with agents at the desk, from my phone through the OpenCode app or overnight while I sleep.";
            partOf = "harness";
            servedBy = [
              "programs.opencode"
              "programs.claude-code"
              "programs.codex"
              "programs.pi-coding-agent"
              "programs.antigravity-cli"
              "programs.mcp"
              "home.packages.grok"
              "home.packages.gnhf"
              "home.packages.tuicr"
              "home.packages.rtk"
            ];
          };
          agents-checked = {
            experience = "Agents follow the same rules in every project and deliver each change as a pull request.";
            partOf = "harness";
            servedBy = [
              "programs.kiwari"
              "home.packages.harness"
              "home.packages.no-mistakes"
              "home.packages.kiwari"
              "home.packages.kata"
              "home.packages.kin"
              "home.packages.ratchet"
            ];
          };
          agents-verified = {
            experience = "Every change is reviewed and tested in the background before it can merge, so problems get caught before they reach me.";
            partOf = "harness";
            servedBy = [
              "systemd.user.services.no-mistakes-daemon"
            ];
          };
          agents-learn = {
            experience = "What agents learned in past sessions comes back in later ones, and they tell me when the system gets in their way.";
            partOf = "harness";
            servedBy = [
              "home.packages.deja-vu"
              "home.packages.sqlite"
              "home.packages.board"
              "home.packages.inbox"
              "home.packages.experiment"
              "home.packages.ca-research"
            ];
          };
          agents-vision = {
            experience = "I draft and refine a project's vision with an agent on an interactive review board.";
            partOf = "harness";
            servedBy = [
              "home.packages.acpx"
              "home.packages.lavish-axi"
            ];
          };
        };

        home.packages = [
          llmPkgs.tuicr
          llmPkgs.gnhf
          promptsPkgs.acpx
          promptsPkgs.lavish-axi
        ];

        codyos.codingAgents.skills = inputs.cognitive-assistant.lib.harness.skills // {
          gnhf = "${llmPkgs.gnhf}/lib/node_modules/gnhf/skills/gnhf";
          inherit (inputs.prompts.lib.skills) vision;
        };

        xdg.configFile."tuicr/config.toml".source = ./tuicr.toml;
        home.file.".no-mistakes/config.yaml".text = ''
          ${builtins.readFile ./no-mistakes.yaml}
          max_concurrent_runs: ${toString host.maxPipelineRuns}
        '';

        systemd.user.services.no-mistakes-daemon.Service.Environment = [
          "LANGFUSE_TRACING_ENVIRONMENT=code-review"
        ];

        programs = {
          opencode.context = prompts.opencode;
          pi-coding-agent.context = prompts.managed-shell;
          claude-code = {
            enable = true;
            enableMcpIntegration = true;
            mutableSettings = true;
            context = prompts.opencode;
            settings = {
              syncClaudeAiSkills = false;
            };
          };
          codex = {
            enable = true;
            enableMcpIntegration = true;
            mutableSettings = true;
            context = prompts.minimal-shell;
          };
          antigravity-cli.context.AGENTS = prompts.minimal-shell;
        };
      };
  };
}
