{
  den.aspects.calibre.nixos =
    {
      pkgs,
      config,
      mkNginxVhost,
      ...
    }:

    let
      inherit (config.codyos.site) domain;
    in
    {
      playbook.needs.books-and-audiobooks = {
        experience = "I find books, read them or send them to my Kobo, and listen to audiobooks.";
        servedBy = [
          "services.audiobookshelf"
          "services.calibre-server"
          "services.calibre-web"
          "services.shelfmark"
          "systemd.services.shelfmark-dirs"
          "services.readarr"
        ];
      };

      codyos.homepage.cards.CalibreWeb = {
        group = "Consume";
        order = 50;
        card = {
          href = "https://books.${domain}";
          icon = "calibre";
          description = "Ebook Reader Software";
        };
      };

      services = {
        calibre-web = {
          enable = true;
          group = "media";
          listen.port = 8083;
          listen.ip = "127.0.0.1";
          options.calibreLibrary = "/mnt/media/Books";
          package = pkgs.calibre-web.overridePythonAttrs (oldAttrs: {
            dependencies = oldAttrs.dependencies ++ oldAttrs.optional-dependencies.kobo;
          });
        };
        calibre-server = {
          enable = true;
          group = "media";
          port = 7007;
          libraries = [ "/mnt/media/Books" ];
          extraFlags = [ "--trusted-ips=127.0.0.1,::1" ];
        };
        nginx.virtualHosts = mkNginxVhost {
          host = "books.${domain}";
          port = config.services.calibre-web.listen.port;
          locationExtraConfig = ''
            # Kobo sync requires large headers
            proxy_busy_buffers_size   1024k;
            proxy_buffers   4 512k;
            proxy_buffer_size   1024k;
            proxy_set_header X-Scheme $scheme;
          '';
        };
      };

      nas.backups.sqlite = [
        {
          name = "calibre-web";
          source = "/var/lib/calibre-web/app.db";
        }
        {
          name = "calibre-library";
          source = "/mnt/media/Books/metadata.db";
        }
      ];
    };
}
