{ inputs, ... }:
{
  den.aspects.harness.provides.to-users.homeManager = {
    imports = [ inputs.kiwari.homeManagerModules.default ];

    programs.kiwari = {
      enable = true;
      grok = true;
      interactiveContext = inputs.prompts.lib.harness.interactive;
      shell = true;
    };
  };
}
