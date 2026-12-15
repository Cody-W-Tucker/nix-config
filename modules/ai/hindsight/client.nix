{ den, inputs, ... }:
{
  den.aspects.harness.includes = [ den.aspects.hindsight.client ];

  den.aspects.hindsight.client.homeManager =
    {
      host,
      osConfig,
      ...
    }:
    let
      endpoints = import ./_endpoints.nix;
      apiUrl =
        if host.localAi then
          "http://127.0.0.1:${toString endpoints.port}"
        else
          "http://${osConfig.codyos.site.hosts.nas.tailscale}:${toString endpoints.tailnetPort}";

    in
    {
      imports = [
        (inputs.cognitive-assistant.lib.harness.hindsight {
          inherit apiUrl;
          inherit (host) localAi;
        })
      ];
    };
}
