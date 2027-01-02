{ den, inputs, ... }:
{
  den.aspects.coding-agents.includes = [ den.aspects.kata ];

  den.aspects.kata.provides.to-users.homeManager =
    { config, ... }:
    {
      imports = [ inputs.kata.homeManagerModules.default ];

      programs.kata = {
        enable = true;
        context = builtins.readFile ./kata.md;
      };

      codyos.codingAgents.skills = config.programs.kata.skills;
    };
}
