{ den, inputs, ... }:
{
  den.aspects.coding-agents.includes = [ den.aspects.kin ];

  den.aspects.kin.provides.to-users.homeManager =
    { config, ... }:
    {
      imports = [ inputs.kintsugi.homeManagerModules.kin ];

      programs.kin.enable = true;
      codyos.codingAgents.skills = config.programs.kin.skills;
    };
}
