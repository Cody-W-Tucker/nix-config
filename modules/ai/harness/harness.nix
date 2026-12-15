{ den, inputs, ... }:
{
  den.default.includes = [ den.aspects.harness ];

  den.aspects.harness.homeManager = {
    imports = [ inputs.cognitive-assistant.lib.harness.agents ];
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
  };
}
