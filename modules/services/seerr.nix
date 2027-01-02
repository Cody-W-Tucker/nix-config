{ den, ... }:
{
  den.aspects = {
    media-downloads.includes = [ den.aspects.seerr ];

    seerr = {
      meta.need = "Anyone at home requests a movie or show and it turns up in the library.";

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
          codyos.homepage.cards.Jellyseerr = {
            group = "Download";
            order = 5;
            card = {
              icon = "jellyseerr";
              href = "https://request.${domain}";
              description = "Request Media Service";
            };
          };

          services.seerr.enable = true;

          services.nginx.virtualHosts = mkNginxVhost {
            host = "request.${domain}";
            inherit (config.services.seerr) port;
            proxyWebsockets = true;
          };

          nas.backups.sqlite = [
            {
              name = "seerr";
              source = "/var/lib/seerr/db/db.sqlite3";
            }
          ];
        };
    };
  };
}
