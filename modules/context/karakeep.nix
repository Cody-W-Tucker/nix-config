{ den, ... }:
{
  den.aspects = {
    context.includes = [ den.aspects.karakeep ];

    karakeep = {
      meta.need = {
        experience = "I save links in Karakeep, find them again and take ideas for CodyOS from them.";
        partOf = "context";
      };

      includes = [ den.aspects.karakeep-triage ];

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
        in
        {
          codyos.homepage.cards.Karakeep = {
            group = "Tools";
            order = 60;
            card = {
              href = "https://karakeep.${domain}";
              icon = "karakeep";
              description = "Bookmark Manager";
            };
          };

          services = {
            karakeep = {
              enable = true;
              extraEnvironment = {
                PORT = "3005";
                DB_WAL_MODE = "true";
                DISABLE_SIGNUPS = "true";
                DISABLE_NEW_RELEASE_CHECK = "true";
                OPENAI_BASE_URL = "http://127.0.0.1:8081/v1";
                OPENAI_API_KEY = "sk-llama-swap";

                INFERENCE_TEXT_MODEL = "qwen-3.5-4b";
                OCR_USE_LLM = "true";
                INFERENCE_IMAGE_MODEL = "qwen-3.5-4b";
                INFERENCE_CONTEXT_LENGTH = "24576";
                INFERENCE_ENABLE_AUTO_SUMMARIZATION = "true";

                EMBEDDING_ENABLE_AUTO_INDEXING = "true";
                EMBEDDING_TEXT_MODEL = "qwen3-embedding-0.6b";
                EMBEDDING_DIMENSIONS = "1024";
                EMBEDDING_CONTEXT_LENGTH = "4096";
                MAX_ASSET_SIZE_MB = "100";
              };
            };

            nginx.virtualHosts = mkNginxVhost {
              host = "karakeep.${domain}";
              port = 3005;
              proxyWebsockets = true;
            };

            restic.backups.nas-files.paths = [
              "/var/lib/karakeep/assets"
              "/var/lib/karakeep/settings.env"
            ];
          };

          nas.backups.sqlite = [
            {
              name = "karakeep";
              source = "/var/lib/karakeep/db.db";
              filename = "db.db";
            }
          ];
        };
    };

    karakeep-triage = {
      meta.need = {
        experience = "Links I save are filed under the agency service they fit or as candidates for CodyOS.";
        partOf = "karakeep";
      };

      nixos =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          triage = pkgs.writeShellScriptBin "karakeep-triage" ''
            exec ${pkgs.python3}/bin/python3 -I ${./_karakeep-triage/triage.py} "$@"
          '';
        in
        {
          users.users.karakeep-triage = {
            isSystemUser = true;
            group = "karakeep-triage";
          };

          users.groups.karakeep-triage = { };
          environment.systemPackages = [ triage ];

          systemd.services.karakeep-triage = {
            description = "Classify Karakeep bookmarks";
            restartIfChanged = false;
            after = [
              "karakeep-web.service"
              "llama-swap.service"
              "laya.service"
            ];
            serviceConfig = {
              Type = "oneshot";
              User = "karakeep-triage";
              Group = "karakeep-triage";
              StateDirectory = "karakeep-triage";
              StateDirectoryMode = "0700";
              LoadCredential = "karakeep-api-key:${config.sops.secrets."karakeep-api-key".path}";
              ExecStart = lib.concatStringsSep " " (
                [
                  "${triage}/bin/karakeep-triage"
                  "--laya-feedback ${config.services.laya.feedbackSocket}"
                  "--services"
                ]
                ++ builtins.attrNames (
                  removeAttrs config.services.laya.classifiers.bookmark-route.questions.route.criteria [ "none" ]
                )
              );
              SupplementaryGroups = [ "laya-feedback" ];
              TimeoutStartSec = "2h";
              Nice = 10;
              ProtectSystem = "strict";
              ProtectHome = true;
              PrivateTmp = true;
              PrivateDevices = true;
              NoNewPrivileges = true;
            };
          };

          systemd.timers.karakeep-triage = {
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = "*-*-* *:30:00";
              Persistent = true;
              RandomizedDelaySec = "5m";
            };
          };

          nas.backups.sqlite = [
            {
              name = "karakeep-triage";
              source = "/var/lib/karakeep-triage/state.sqlite";
              filename = "state.sqlite";
            }
          ];
        };
    };

    hermes-cody.nixos =
      {
        lib,
        pkgs,
        ...
      }:
      {
        services.hermes-agent.mcpServers.karakeep = {
          command = lib.getExe' pkgs.nodejs "npx";
          args = [
            "-y"
            "@karakeep/mcp"
          ];
          env = {
            KARAKEEP_API_ADDR = "http://127.0.0.1:3005";
            KARAKEEP_API_KEY = "\${KARAKEEP_API_KEY}";
          };
        };

        codyos.hermes-agent.services.karakeep = {
          use = "Cody's bookmarks.";
          via = "the `karakeep` MCP server";
        };
      };
  };
}
