{ inputs, ... }:
{
  den.aspects.harness.homeManager = {
    imports = [ inputs.cognitive-assistant.lib.harness.inbox ];
    sops.secrets."discord-inbox-webhook" = { };
  };
}
