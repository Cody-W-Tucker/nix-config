{ den, ... }:
{
  den.aspects = {
    read.includes = [ den.aspects.karakeep ];
    harness.includes = [ den.aspects.karakeep.client ];

    karakeep = {
      meta.need = {
        experience = "I save links in Karakeep, find them again and take ideas for CodyOS from them.";
        partOf = "read";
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
            group = "Read";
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

      client.provides.to-users.homeManager =
        {
          config,
          lib,
          osConfig,
          pkgs,
          ...
        }:
        let
          karakeepMcp = pkgs.writeShellApplication {
            name = "karakeep-mcp";
            runtimeInputs = [ pkgs.nodejs ];
            text = ''
              export KARAKEEP_API_ADDR="https://karakeep.${osConfig.codyos.site.domain}"
              KARAKEEP_API_KEY="$(< ${config.sops.secrets.karakeep-api-key.path})"
              export KARAKEEP_API_KEY
              exec npx -y @karakeep/mcp "$@"
            '';
          };
        in
        {
          sops.secrets.karakeep-api-key = { };
          programs.mcp.servers.karakeep.command = lib.getExe karakeepMcp;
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
          services = {
            seo = "search engines and AI assistants crawl, index and rank the client's site for priority queries";
            paid-media = "Google, Meta and LinkedIn ad spend run to a target cost per qualified lead or acquisition";
            social-media = "an organic social calendar of approved posts in the client's voice, with monthly readouts";
            content-marketing = "an editorial program of evidence-backed articles, pages or videos that convert";
            email-marketing = "lifecycle flows and campaigns sent to an opted-in list, with deliverability kept healthy";
            cro = "prioritized, evidence-backed changes to a conversion surface such as a landing page or checkout";
            web-design = "a new or redesigned website that keeps its URLs, works on every device and converts";
            analytics = "KPIs and conversion events tracked correctly and reported monthly against a baseline";
            lead-generation = "outbound email to an evidence-qualified prospect list that books qualified meetings";
            public-relations = "earned press coverage in target outlets from approved pitches";
            influencer-marketing = "paid, gifted or affiliate creator placements with disclosure and tracked outcomes";
            marketing-strategy = "a sequenced marketing plan built on market, competitor and customer evidence";
            account-management = "client reporting, commitments, scope decisions and renewal";
            workflow-enablement = "one of a client's recurring business jobs run as an agent workflow inside the client's own tools; not tooling for running one's own servers, models or agents";
          };
          distill = {
            learnFromTeacher = true;
            calibrateOn = [
              "human"
              "imported"
              "teacher"
            ];
            calibrationShare = 0.2;
          };
        in
        {
          services.laya.classifiers.bookmark-route = distill // {
            questions = {
              route = {
                type = "choice";
                instructions = "Which one agency service is this saved source most worth inspecting for, as a method, tool or worked example for delivering that service to a client? Each service is named by the job it delivers for a client. Choose the single best fit. Answer none if no service clearly fits; sharing a topic is not enough.";
                criteria = services // {
                  none = "no agency service clearly fits";
                };
              };
              codyos = {
                type = "noul";
                instructions = "Could CodyOS adopt or adapt something specific from this saved source? CodyOS is a self-hosted personal operating system: self-hosted services, composable system capabilities, local models, and agents that test changes before a human approves deployment. Answer yes only if you can name both what CodyOS would borrow (a tool, capability or practice; a design pattern counts with nothing to install) and what it would improve. Sharing a topic is not enough. Yes means worth reviewing, not worth adopting. Answer regardless of whether it also fits an agency service.";
              };
            };
          };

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
        config,
        lib,
        pkgs,
        ...
      }:
      {
        sops.secrets."karakeep-api-key" = { };

        services.hermes-agent.mcpServers.karakeep = {
          command = lib.getExe' pkgs.nodejs "npx";
          args = [
            "-y"
            "@karakeep/mcp@${config.services.karakeep.package.version}"
          ];
          env = {
            KARAKEEP_API_ADDR = "http://127.0.0.1:3005";
            KARAKEEP_API_KEY = "\${KARAKEEP_API_KEY}";
          };
        };

        codyos.hermes-agent = {
          extraEnvLines = [ "KARAKEEP_API_KEY=${config.sops.placeholder."karakeep-api-key"}" ];
          services.karakeep = {
            use = "Cody's bookmarks.";
            via = "the `karakeep` MCP server";
          };
        };
      };
  };
}
