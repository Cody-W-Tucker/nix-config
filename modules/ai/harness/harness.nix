{ den, inputs, ... }:
{
  den = {
    default.includes = [ den.aspects.harness ];

    aspects = {
      beast.includes = [ den.aspects.deja.beast ];
      deja.beast.provides.to-users.homeManager = inputs.cognitive-assistant.lib.harness.dejaDesktop;

      harness.homeManager =
        { host, osConfig, ... }:
        let
          shared = inputs.cognitive-assistant.lib.harness;
          embedding = import ./_deja-embedding.nix (
            if host.localAi then "127.0.0.1" else osConfig.codyos.site.hosts.nas.tailscale
          );
        in
        {
          imports = [
            inputs.playbook.homeManagerModules.default
            (shared.agents inputs.prompts.lib.context)
            shared.antigravity
            (shared.deja embedding)
            (shared.experiment "${osConfig.codyos.site.user.home}/Projects/prompts")
            shared.inbox
            (shared.mcp host.localAi)
            shared.opencode
            shared.pi
            shared.playbook
            shared.runtime
            shared.skills
          ];
          sops.secrets = {
            karakeep-api-key = { };
            hister-access-token = { };
            "discord-inbox-webhook" = { };
          };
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
                "home.packages.experiment"
              ];
            };
          };
        };
    };
  };
}
