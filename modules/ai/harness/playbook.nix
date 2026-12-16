{ inputs, ... }:
{
  den.aspects.harness.homeManager = {
    imports = [ inputs.playbook.homeManagerModules.default ];

    programs.playbook = {
      enable = true;
      grok = true;
      shell = true;
    };
  };
}
