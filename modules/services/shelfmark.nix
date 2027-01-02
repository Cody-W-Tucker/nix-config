{ den, ... }:
{
  den.aspects = {
    media-downloads.includes = [ den.aspects.shelfmark ];

    shelfmark = {
      meta.need = "I find books and audiobooks to add to the library.";

      nixos =
        {
          config,
          lib,
          mkNginxVhost,
          pkgs,
          ...
        }:

        let
          inherit (config.codyos.site) domain;
          cfg = config.services.shelfmark;
          downloads = "/mnt/media/Downloads";
          audiobooks = "/mnt/media/AudioBookShelf";
          port = lib.toInt cfg.environment.FLASK_PORT;
        in
        {
          codyos.homepage.cards.Shelfmark = {
            group = "Download";
            order = 40;
            card = {
              href = "https://shelfmark.${domain}";
              icon = "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons@master/png/shelfmark.png";
              description = "Audiobook Search";
            };
          };

          users.users.shelfmark = {
            isSystemUser = true;
            group = "media";
            uid = 340;
            description = "Shelfmark book/audiobook downloader";
          };

          services = {
            flaresolverr.enable = true;

            shelfmark = {
              enable = true;
              environment = {
                SEARCH_MODE = "universal";
                FLASK_HOST = config.vpnNamespaces.wg.namespaceAddress;

                EXT_BYPASSER_URL = "http://127.0.0.1:${toString config.services.flaresolverr.port}";

                INGEST_DIR = "${downloads}/Shelfmark";
                HARDLINK_TORRENTS = "false";
                TRANSMISSION_DOWNLOAD_DIR = "${downloads}/books";
                DESTINATION_AUDIOBOOK = "${audiobooks}/Books";
                HARDLINK_TORRENTS_AUDIOBOOK = "false";
                FILE_ORGANIZATION_AUDIOBOOK = "organize";
                TEMPLATE_AUDIOBOOK_ORGANIZE = "{Author}/{Title}/{Title}";

                CALIBRE_WEB_URL = "https://books.${domain}";
                AUDIOBOOK_LIBRARY_URL = "https://audiobooks.${domain}";

                SESSION_COOKIE_SECURE = "true";
              };
            };

            nginx.virtualHosts = mkNginxVhost {
              host = "shelfmark.${domain}";
              inherit port;
              proxyHost = config.vpnNamespaces.wg.namespaceAddress;
              proxyWebsockets = true;
            };
          };

          vpnNamespaces.wg.portMappings = [ port ];

          systemd.services = {
            shelfmark-dirs = {
              description = "Create the Shelfmark destinations on the mounted media filesystem";
              unitConfig.RequiresMountsFor = [
                downloads
                audiobooks
              ];
              serviceConfig = {
                Type = "oneshot";
                ExecStart = "${pkgs.coreutils}/bin/install -d -o root -g media -m 2775 ${cfg.environment.INGEST_DIR} ${cfg.environment.DESTINATION_AUDIOBOOK}";
              };
            };

            shelfmark = {
              after = [
                "shelfmark-dirs.service"
                "flaresolverr.service"
              ];
              requires = [ "shelfmark-dirs.service" ];
              wants = [ "flaresolverr.service" ];
              vpnConfinement = {
                enable = true;
                vpnNamespace = "wg";
              };
              unitConfig.RequiresMountsFor = [
                downloads
                audiobooks
              ];
              serviceConfig = {
                DynamicUser = lib.mkForce false;
                User = "shelfmark";
                Group = "media";
                PrivateUsers = lib.mkForce false;
                StateDirectoryMode = "0750";
                UMask = lib.mkForce "0002";
                ReadWritePaths = [
                  downloads
                  audiobooks
                ];
              };
            };
          };
        };
    };
  };
}
