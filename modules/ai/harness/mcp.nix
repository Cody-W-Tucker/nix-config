{ inputs, ... }:
{
  den.aspects.harness.homeManager =
    { host, ... }:
    {
      imports = [ (inputs.cognitive-assistant.lib.harness.mcp host.localAi) ];
      sops.secrets.karakeep-api-key = { };
      sops.secrets.hister-access-token = { };
    };
}
