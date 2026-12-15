{ inputs, ... }:
{
  den.aspects.harness.homeManager.imports = [ inputs.cognitive-assistant.lib.harness.antigravity ];
}
