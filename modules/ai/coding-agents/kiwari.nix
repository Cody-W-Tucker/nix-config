{ den, inputs, ... }:
{
  den.aspects.coding-agents.includes = [ den.aspects.kiwari ];

  den.aspects.kiwari.provides.to-users.homeManager =
    { config, pkgs, ... }:
    {
      imports = [ inputs.kiwari.homeManagerModules.default ];

      home.packages = [ inputs.kiwari.packages.${pkgs.stdenv.hostPlatform.system}.kiwari ];

      codyos.codingAgents.skills = config.programs.kiwari.skills;

      programs.kiwari = {
        enable = true;
        grok = true;
        interactiveContext = inputs.prompts.lib.harness.interactive;
        shell = true;
      };
    };
}
