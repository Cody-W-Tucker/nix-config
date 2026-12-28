{ inputs, ... }:
{
  den.aspects.harness.provides.to-users.homeManager = {
    imports = [ inputs.playbook.homeManagerModules.default ];

    programs.playbook = {
      enable = true;
      grok = true;
      interactiveContext = inputs.prompts.lib.harness.interactive;
      shell = true;
    };
  };
}
