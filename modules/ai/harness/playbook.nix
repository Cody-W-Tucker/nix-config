{ inputs, ... }:
{
  den.aspects.harness.homeManager = {
    imports = [
      inputs.playbook.homeManagerModules.default
      inputs.cognitive-assistant.lib.harness.playbook
    ];
  };
}
