{ den, ... }:
{
  den.aspects = {
    media.includes = [ den.aspects.jellyfin ];

    jellyfin = {
      meta.need = "Everyone at home watches our movies and TV.";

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
          codyos.homepage.cards.Jellyfin = {
            group = "Consume";
            order = 10;
            card = {
              icon = "jellyfin";
              href = "https://media.${domain}";
              description = "Media Server";
            };
          };

          users.users.jellyfin.extraGroups = [
            "render"
            "video"
          ];

          services.jellyfin = {
            enable = true;
            group = "media";
          };

          services.nginx.virtualHosts = mkNginxVhost {
            host = "media.${domain}";
            port = 8096;
            proxyWebsockets = true;
          };

          nas.backups.sqlite = [
            {
              name = "jellyfin";
              source = "/var/lib/jellyfin/data/jellyfin.db";
            }
          ];
        };
    };
  };
}
