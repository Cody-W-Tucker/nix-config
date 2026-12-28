{ den, ... }:
{
  den.aspects = {
    context.includes = [ den.aspects.miniflux ];

    miniflux = {
      meta.need = {
        experience = "I catch up on my RSS feeds in Miniflux.";
        partOf = "context";
      };

      includes = [ den.aspects.miniflux-curator ];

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

    miniflux-curator = {
      meta.need = {
        experience = "Articles unlike anything I bookmark are marked read, so what stays unread is worth reading.";
        partOf = "miniflux";
      };

      nixos =
        {
          config,
          inputs,
          lib,
          pkgs,
          ...
        }:
        {
          sops.templates."miniflux-curator-env".content = ''
            MINIFLUX_API_KEY=${config.sops.placeholder."miniflux/API_KEY"}
            KARAKEEP_API_KEY=${config.sops.placeholder."karakeep-api-key"}
          '';

          users.users.miniflux-curator = {
            isSystemUser = true;
            group = "miniflux-curator";
          };
          users.groups.miniflux-curator = { };

          systemd.services.miniflux-curator = {
            description = "Miniflux RSS Auto-Curator";
            startAt = "*-*-* 07:15,23:15";
            environment = {
              MINIFLUX_URL = "http://127.0.0.1:7777";
              KARAKEEP_URL = "https://karakeep.${config.codyos.site.domain}";
              OPENAI_HOST = "http://127.0.0.1:8081";
              EMBED_MODEL = "qwen3-embedding-0.6b";
              AUTO_MARK_READ_BELOW = "4.5";
              LIMIT_UNREAD = "400";
              DRY_RUN = "false";
              BATCH_SIZE = "64";
              KARAKEEP_FETCH_LIMIT = "100";
              REFERENCE_LIMIT = "50";
              STATE_FILE = "/var/lib/miniflux-curator/state.json";
            };
            serviceConfig = {
              Type = "oneshot";
              User = "miniflux-curator";
              Group = "miniflux-curator";
              StateDirectory = "miniflux-curator";
              StateDirectoryMode = "0750";
              WorkingDirectory = "/var/lib/miniflux-curator";
              EnvironmentFile = config.sops.templates."miniflux-curator-env".path;
              ExecStart =
                lib.getExe' inputs.miniflux-curator.packages.${pkgs.stdenv.hostPlatform.system}.default
                  "miniflux-curator";
            };
          };
        };
    };
  };
}
