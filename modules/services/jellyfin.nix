{ den, ... }:
{
  den.aspects = {
    media.server.includes = [ den.aspects.jellyfin ];

    jellyfin = {
      meta.need = "Everyone at home watches our movies and TV.";

      nixos =
        {
          config,
          lib,
          mkNginxVhost,
          ...
        }:

        let
          inherit (config.codyos.site) domain;
        in
        {
          codyos.homepage.cards.Jellyfin = {
            group = "Watch";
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

          systemd.services.jellyfin.serviceConfig.UMask = lib.mkForce "0002";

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
