{ inputs, ... }:
{
  den.aspects.harness.homeManager = {
    imports = [ inputs.cognitive-assistant.lib.harness.mcp ];
    sops.secrets.karakeep-api-key = { };
    sops.secrets.hister-access-token = { };
  };
}
