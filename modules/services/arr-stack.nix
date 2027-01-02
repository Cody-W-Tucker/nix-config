{ den, ... }:
{
  den.aspects = {
    media-downloads.includes = [ den.aspects.arr-stack ];

    arr-stack = {
      meta.need = "Requested movies, shows, music and books are found, fetched and subtitled for me.";

      nixos =
        {
          config,
          lib,
          mkNginxVhost,
          ...
        }:

        let
          inherit (config.codyos.site) domain;
          confinedServices = [
            "prowlarr"
            "sonarr"
            "radarr"
            "readarr"
            "bazarr"
            "lidarr"
            "flaresolverr"
          ];
          webApps = lib.remove "flaresolverr" confinedServices;
          mediaServices = lib.remove "prowlarr" webApps;
          mediaServiceSet = lib.genAttrs mediaServices (_: true);
          servarrServices = lib.remove "bazarr" webApps;
          inherit (config.vpnNamespaces.wg) namespaceAddress;
          appPorts = [
            config.services.bazarr.settings.general.port
          ]
          ++ map (name: config.services.${name}.settings.server.port) servarrServices;
          mkConfinedVhost =
            name:
            mkNginxVhost (
              (
                if name == "bazarr" then
                  {
                    host = "bazarr.${domain}";
                    inherit (config.services.bazarr.settings.general) port;
                  }
                else
                  { service = name; }
              )
              // {
                proxyHost = namespaceAddress;
                sso = true;
                ssoBypass = [
                  "/api/"
                  "~ ^/[0-9]+/(api|download)"
                ];
              }
            );
        in
        {
          codyos.homepage.cards =
            lib.mapAttrs
              (name: card: {
                group = "Download";
                inherit (card) order;
                card = {
                  href = "https://${lib.toLower name}.${domain}";
                  icon = lib.toLower name;
                  inherit (card) description;
                };
              })
              {
                Sonarr = {
                  order = 10;
                  description = "Tv Show Search";
                };
                Radarr = {
                  order = 20;
                  description = "Movie Search";
                };
                Readarr = {
                  order = 30;
                  description = "Book Search";
                };
                Lidarr = {
                  order = 50;
                  description = "Music Search";
                };
                Bazarr = {
                  order = 60;
                  description = "Subtitle Search";
                };
              };

          services = lib.mkMerge [
            (lib.genAttrs mediaServices (_: {
              enable = true;
              group = "media";
            }))
            (lib.genAttrs servarrServices (_: {
              settings.auth.method = "External";
            }))
            {
              prowlarr.enable = true;
              flaresolverr.enable = true;

              nginx.virtualHosts = lib.mergeAttrsList (map mkConfinedVhost webApps);
            }
          ];

          systemd.services = lib.genAttrs confinedServices (
            name:
            {
              vpnConfinement = {
                enable = true;
                vpnNamespace = "wg";
              };
            }
            // lib.optionalAttrs (builtins.hasAttr name mediaServiceSet) {
              serviceConfig.UMask = lib.mkForce "0002";
            }
          );

          vpnNamespaces.wg.portMappings = appPorts;

          nas.backups.sqlite = [
            {
              name = "radarr";
              source = "/var/lib/radarr/.config/Radarr/radarr.db";
            }
            {
              name = "sonarr";
              source = "/var/lib/sonarr/.config/NzbDrone/sonarr.db";
            }
            {
              name = "lidarr";
              source = "/var/lib/lidarr/.config/Lidarr/lidarr.db";
            }
            {
              name = "readarr";
              source = "/var/lib/readarr/readarr.db";
            }
            {
              name = "bazarr";
              source = "/var/lib/bazarr/db/bazarr.db";
            }
            {
              name = "prowlarr";
              source = "/var/lib/prowlarr/prowlarr.db";
            }
          ];
        };
    };
  };
}
