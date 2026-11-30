{
  den.aspects.shelfmark.nixos =
    {
      config,
      lib,
      pkgs,
      mkNginxVhost,
      ...
    }:

    let
      inherit (config.codyos.site) domain;
      cfg = config.services.shelfmark;
      downloads = "/mnt/media/Downloads";
      audiobooks = "/mnt/media/AudioBookShelf";
    in
    {
      codyos.homepage.cards.Shelfmark = {
        group = "Manage";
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
          package = pkgs.unstable.shelfmark;
          environment = {
            SEARCH_MODE = "universal";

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
          port = lib.toInt cfg.environment.FLASK_PORT;
          proxyWebsockets = true;
        };
      };

      systemd.services = {
        shelfmark-dirs = {
          description = "Create Shelfmark staging directory on the mounted media filesystem";
          unitConfig.RequiresMountsFor = downloads;
          serviceConfig = {
            Type = "oneshot";
            ExecStart = [
              "${pkgs.coreutils}/bin/mkdir -p ${cfg.environment.INGEST_DIR}"
              "${pkgs.coreutils}/bin/chown root:media ${cfg.environment.INGEST_DIR}"
              "${pkgs.coreutils}/bin/chmod 2775 ${cfg.environment.INGEST_DIR}"
            ];
          };
        };

        shelfmark = {
          after = [
            "shelfmark-dirs.service"
            "flaresolverr.service"
          ];
          requires = [ "shelfmark-dirs.service" ];
          wants = [ "flaresolverr.service" ];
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
}
