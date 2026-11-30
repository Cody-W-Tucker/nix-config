{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.castsponsorskip ];

  den.aspects.castsponsorskip.nixos =
    { host, ... }:
    {
      services.castsponsorskip.enable = true;

      networking.firewall.interfaces.${host.lanInterface}.allowedUDPPorts = [ 5353 ];
    };
}
