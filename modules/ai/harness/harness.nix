{ den, ... }:
let
  agentContext =
    shell:
    builtins.replaceStrings [ "@environment@" ] [ (builtins.readFile shell) ] (
      builtins.readFile ./context/agents.md
    );
  managed = agentContext ./context/managed-shell.md;
  minimal = agentContext ./context/minimal-shell.md;
in
{
  den.default.includes = [ den.aspects.harness ];

  den.aspects.harness.homeManager =
    { inputs, pkgs, ... }:
    let
      llmPkgs = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      playbook.needs = {
        agents.experience = "Coding agents work on my system and my projects with me.";
        agents-anywhere = {
          experience = "I code with agents at the desk, or from my phone through the OpenCode app, on whichever subscription has usage left.";
          partOf = "agents";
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
          experience = "Agents change my system and projects, and nothing reaches main or a machine unchecked.";
          partOf = "agents";
          servedBy = [
            "programs.playbook"
            "home.packages.playbook-harness"
            "home.packages.no-mistakes"
            "home.packages.project"
          ];
        };
        agents-learn = {
          experience = "What agents learned in past sessions comes back in later ones, and they tell me when the system gets in their way.";
          partOf = "agents";
          servedBy = [
            "home.packages.deja-vu"
            "home.packages.sqlite"
            "home.packages.inbox"
          ];
        };
      };

      home.packages = with llmPkgs; [
        grok
        tuicr
        gnhf
        no-mistakes
      ];

      codyos.harness.skills = {
        gnhf = "${llmPkgs.gnhf}/lib/node_modules/gnhf/skills/gnhf";
        no-mistakes = "${llmPkgs.no-mistakes.src}/skills/no-mistakes";
      };

      xdg.configFile."tuicr/config.toml".source = ./tuicr.toml;

      programs = {
        opencode.context = managed;
        pi-coding-agent.context = managed;
        claude-code = {
          enable = true;
          enableMcpIntegration = true;
          mutableSettings = true;
          context = managed;
          agents.explore = ./context/explore-agent.md;
          settings = {
            env.CLAUDE_CODE_SUBAGENT_MODEL = "haiku";
            syncClaudeAiSkills = false;
          };
        };
        codex = {
          enable = true;
          enableMcpIntegration = true;
          mutableSettings = true;
          context = minimal;
        };
        antigravity-cli.context.AGENTS = minimal;
      };
    };
}
