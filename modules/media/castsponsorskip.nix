{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.castsponsorskip ];

  den.aspects.castsponsorskip.nixos = {
    services.castsponsorskip.enable = true;

    networking.firewall.allowedUDPPorts = [ 5353 ];
  };
}
