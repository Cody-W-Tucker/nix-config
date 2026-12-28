{ den, ... }:
{
  den.aspects = {
    home.includes = [ den.aspects.dawarich ];

    dawarich = {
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
            group = "Home";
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

    hermes-cody.nixos =
      { config, ... }:
      {
        sops.secrets."dawarich-api-key" = { };

        services.hermes-agent.environment.DAWARICH_BASE_URL = "https://tracker.${config.codyos.site.domain}";

        codyos.hermes-agent = {
          extraEnvLines = [ "DAWARICH_API_KEY=${config.sops.placeholder."dawarich-api-key"}" ];
          services.dawarich = {
            use = "Cody's location history: visits, places, trips and routes. You can read and change it.";
            via = "its API at `$DAWARICH_BASE_URL/api/v1` with `Authorization: Bearer $DAWARICH_API_KEY`; the endpoints are listed at `$DAWARICH_BASE_URL/api-docs/v1/swagger.yaml`";
          };
        };
      };
  };
}
