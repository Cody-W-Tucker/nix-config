{ den, inputs, ... }:
{
  den.aspects.coding-agents.includes = [ den.aspects.kata ];

  den.aspects.kata = {
    meta.need = {
      experience = "Changes move from isolated worktrees through review to merged pull requests with kata.";
      partOf = "harness";
    };

    provides.to-users.homeManager =
      { config, ... }:
      {
        imports = [ inputs.kata.homeManagerModules.default ];

        programs.kata = {
          enable = true;
          context = builtins.readFile ./kata.md;
        };

        codyos.codingAgents.skills = config.programs.kata.skills;
      };
  };
}
