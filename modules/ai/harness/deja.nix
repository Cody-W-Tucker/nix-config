{ den, inputs, ... }:
{
  den.aspects = {
    beast.includes = [ den.aspects.deja.beast ];

    deja.beast.provides.to-users.homeManager = inputs.cognitive-assistant.lib.harness.dejaDesktop;

    harness.homeManager =
      {
        host,
        osConfig,
        ...
      }:
      let
        embedding = import ./_deja-embedding.nix (
          if host.localAi then "127.0.0.1" else osConfig.codyos.site.hosts.nas.tailscale
        );
      in
      {
        imports = [ (inputs.cognitive-assistant.lib.harness.deja embedding) ];
      };
  };
}
