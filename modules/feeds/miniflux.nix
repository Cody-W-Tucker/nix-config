{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.miniflux ];

  den.aspects.miniflux = {
    meta.need = {
      experience = "I catch up on my RSS feeds in Miniflux.";
      partOf = "context";
    };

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
        codyos.homepage.cards.Miniflux = {
          group = "Consume";
          order = 60;
          card = {
            href = "https://rss.${domain}";
            icon = "miniflux";
            description = "RSS Reader";
          };
        };

        sops = {
          secrets = {
            "miniflux/ADMIN_PASSWORD" = { };
            "miniflux/ADMIN_USERNAME" = { };
            "miniflux/API_KEY" = { };
            "karakeep-api-key" = {
              group = "users";
              mode = "0440";
            };
          };

          templates."miniflux-credentials".content = ''
            ADMIN_USERNAME=${config.sops.placeholder."miniflux/ADMIN_USERNAME"}
            ADMIN_PASSWORD=${config.sops.placeholder."miniflux/ADMIN_PASSWORD"}
          '';
        };

        services = {
          miniflux = {
            enable = true;
            config = {
              CLEANUP_FREQUENCY = 48;
              LISTEN_ADDR = "localhost:7777";
              BASE_URL = "https://rss.${domain}";
              INTEGRATION_ALLOW_PRIVATE_NETWORKS = "1";
            };
            adminCredentialsFile = config.sops.templates."miniflux-credentials".path;
          };

          nginx.virtualHosts = mkNginxVhost {
            host = "rss.${domain}";
            port = 7777;
          };
        };
      };
  };
}
