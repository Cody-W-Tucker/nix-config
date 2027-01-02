{ den, inputs, ... }:
{
  den.aspects.coding-agents.includes = [ den.aspects.kin ];

  den.aspects.kin = {
    meta.need = {
      experience = "I can inspect what each host needs, what is uncovered, and which workarounds are due with kin.";
      partOf = "harness";
    };

    provides.to-users.homeManager =
      { config, ... }:
      {
        imports = [ inputs.kintsugi.homeManagerModules.kin ];

        programs.kin.enable = true;
        codyos.codingAgents.skills = config.programs.kin.skills;
      };
  };
}
