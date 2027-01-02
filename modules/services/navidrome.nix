{ den, ... }:
{
  den.aspects = {
    media.server.includes = [ den.aspects.navidrome ];
    media.client.includes = [ den.aspects.navidrome.client ];

    navidrome = {
      meta.need = "I play my music library in Feishin.";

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
          codyos.homepage.cards.Navidrome = {
            group = "Watch";
            order = 20;
            card = {
              href = "https://music.${domain}";
              icon = "navidrome";
              description = "Music Server";
            };
          };

          services.navidrome = {
            enable = true;
            group = "media";
            settings = {
              MusicFolder = "/mnt/media/Music";
            };
          };

          services.nginx.virtualHosts = mkNginxVhost {
            host = "music.${domain}";
            port = config.services.navidrome.settings.Port;
          };

          nas.backups.sqlite = [
            {
              name = "navidrome";
              source = "/var/lib/navidrome/navidrome.db";
            }
          ];
        };

      client.provides.to-users.homeManager =
        { pkgs, ... }:
        {
          kintsugi.needs.navidrome = {
            experience = "I play my music library in Feishin.";
            partOf = "watch";
            servedBy = [ "home.packages.feishin" ];
          };

          home.packages = [ pkgs.feishin ];
        };
    };
  };
}
