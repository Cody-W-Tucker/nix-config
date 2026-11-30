{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.castsponsorskip ];

  den.aspects.castsponsorskip.nixos =
    { config, host, ... }:
    {
      sops.secrets."castsponsorskip-env" = { };

      services.castsponsorskip.enable = true;

      systemd.services.castsponsorskip.serviceConfig.EnvironmentFile =
        config.sops.secrets."castsponsorskip-env".path;

      networking.firewall.interfaces.${host.lanInterface}.allowedUDPPorts = [ 5353 ];
    };
}
