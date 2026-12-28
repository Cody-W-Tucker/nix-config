{ den, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.gaming ];

  den.aspects.gaming.nixos = {
    programs = {
      steam.enable = true;
      gamemode.enable = true;
    };
  };
}
