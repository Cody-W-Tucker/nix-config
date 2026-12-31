{ den, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.kdeconnect ];

  den.aspects.kdeconnect = {
    nixos.programs.kdeconnect.openFirewall = true;

    provides.to-users.homeManager =
      { pkgs, ... }:
      {
        kintsugi.needs.phone-and-desktop = {
          experience = "My phone pairs with the desktop and its contacts show up there.";
          servedBy = [
            "services.kdeconnect"
            "home.packages.kpeople"
          ];
        };

        home.packages = [ pkgs.kdePackages.kpeople ];

        services.kdeconnect = {
          enable = true;
          indicator = true;
        };
      };
  };
}
