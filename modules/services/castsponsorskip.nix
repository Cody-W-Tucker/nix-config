{ den, ... }:
{
  den.aspects.media.server.includes = [ den.aspects.castsponsorskip ];

  den.aspects.castsponsorskip = {
    meta.need = "Sponsor segments are skipped when YouTube plays on the TV.";

    nixos =
      { config, host, ... }:
      {
        sops.secrets."castsponsorskip-env" = { };

        services.castsponsorskip.enable = true;

        systemd.services.castsponsorskip.serviceConfig.EnvironmentFile =
          config.sops.secrets."castsponsorskip-env".path;

        networking.firewall.interfaces.${host.lanInterface}.allowedUDPPorts = [ 5353 ];
      };
  };
}
