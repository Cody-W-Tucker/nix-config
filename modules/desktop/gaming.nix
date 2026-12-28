{ den, ... }:
{
  den.aspects.beast.includes = [ den.aspects.gaming ];

  den.aspects.gaming.nixos = {
    programs = {
      steam.enable = true;
      gamemode.enable = true;
    };
  };
}
