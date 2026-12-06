{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.castsponsorskip ];

  den.aspects.castsponsorskip.nixos =
    { config, host, ... }:
    {
      playbook.needs.tv-sponsor-skip = {
        experience = "Sponsor segments are skipped when YouTube plays on the TV.";
        servedBy = [
          "services.castsponsorskip"
        ];
      };

      sops.secrets."castsponsorskip-env" = { };

      services.castsponsorskip.enable = true;

      systemd.services.castsponsorskip.serviceConfig.EnvironmentFile =
        config.sops.secrets."castsponsorskip-env".path;

      networking.firewall.interfaces.${host.lanInterface}.allowedUDPPorts = [ 5353 ];
    };
}
