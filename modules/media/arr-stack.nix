{
  den.aspects.arr-stack.nixos =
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
                port = config.services.bazarr.settings.general.port;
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
      playbook.needs.video-and-tv = {
        experience = "I watch movies and TV and request new titles from one library.";
        servedBy = [
          "services.jellyfin"
          "services.seerr"
          "services.radarr"
          "services.sonarr"
          "services.prowlarr"
          "services.bazarr"
          "services.flaresolverr"
          "services.transmission"
        ];
      };

      codyos.homepage.cards =
        lib.mapAttrs
          (name: card: {
            group = "Manage";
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

      systemd.services = lib.genAttrs confinedServices (_: {
        vpnConfinement = {
          enable = true;
          vpnNamespace = "wg";
        };
      });

      vpnNamespaces.wg.portMappings = appPorts;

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
}
