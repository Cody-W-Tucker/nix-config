{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.dawarich ];

  den.aspects.dawarich = {
    meta.need = "I can look back at where I have been, including when I visited clients.";

    nixos =
      {
        config,
        mkNginxVhost,
        ...
      }:

      let
        inherit (config.codyos.site) domain;
      in
      {
        codyos.homepage.cards.Dawarich = {
          group = "Collect";
          order = 30;
          card = {
            href = "https://tracker.${domain}";
            icon = "dawarich";
            description = "Location Tracking";
          };
        };

        sops.secrets."dawarich-secret-key-base" = { };

        services.dawarich = {
          enable = true;
          localDomain = "tracker.${domain}";
          secretKeyBaseFile = config.sops.secrets."dawarich-secret-key-base".path;
        };

        services.nginx.virtualHosts = mkNginxVhost {
          host = "tracker.${domain}";
          locations = { };
        };
      };
  };
}
