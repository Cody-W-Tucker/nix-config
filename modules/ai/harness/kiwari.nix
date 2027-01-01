{ den, inputs, ... }:
{
  den.aspects.harness.includes = [ den.aspects.kiwari ];

  den.aspects.kiwari.provides.to-users.homeManager =
    { config, pkgs, ... }:
    {
      imports = [ inputs.kiwari.homeManagerModules.default ];

      home.packages = [ inputs.kiwari.packages.${pkgs.stdenv.hostPlatform.system}.kiwari ];

      codyos.harness.skills = config.programs.kiwari.skills;

      programs.kiwari = {
        enable = true;
        grok = true;
        interactiveContext = inputs.prompts.lib.harness.interactive;
        shell = true;
      };
    };
}
