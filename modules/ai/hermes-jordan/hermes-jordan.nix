{
  den,
  inputs,
  ...
}:
{
  den.aspects.nas.includes = [ den.aspects.hermes-jordan ];

  den.aspects.hermes-jordan = {
    meta.need = {
      experience = "Jordan has her own Hermes on her phone, with our home, recipes, budget and documents, and her own chats and accounts.";
      partOf = "local-ai";
      servedBy = [
        "systemd.services.hermes-jordan"
        "users.users.hermes-jordan"
      ];
    };

    nixos =
      {
        config,
        lib,
        pkgs,
        mkNginxVhost,
        ...
      }:
      let
        inherit (config.codyos.site) domain;
        common = import "${inputs.hermes-agent}/nix/moduleCommon.nix" { inherit lib; };
        mine = config.services.hermes-agent;
        user = "hermes-jordan";
        stateDir = "/var/lib/${user}";
        hermesHome = "${stateDir}/.hermes";
        webappPort = 9120;
        hindsightPort = (import ../hindsight/_endpoints.nix).port;
        hindsightProxyPort = 8889;
        hindsightProxy = pkgs.writeScriptBin "hindsight-jordan-proxy" ''
          #!${pkgs.python3}/bin/python
          ${builtins.readFile ./hindsight-jordan-proxy.py}
        '';
        publicUrl = "https://hermes-jordan.${domain}";
        llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
        localEndpoint = {
          base_url = "http://127.0.0.1:8081/v1";
          api_key = "local-only";
        };
        localModel =
          model:
          localEndpoint
          // {
            provider = "custom";
            inherit model;
          };
        fromMine = names: lib.filter (p: lib.elem (lib.getName p) names);
        hindsightPlugin = pkgs.runCommand "hermes-plugin-hindsight" { } ''
          cp -R ${llmAgents.hindsight.src}/hindsight-integrations/hermes "$out"
        '';
        skills = pkgs.linkFarm "hermes-jordan-skills" {
          "household/household" = pkgs.writeTextDir "SKILL.md" ''
            ---
            name: household
            description: The household services you reach for Jordan and how to use each.
            ---
            You run on the family NAS as the `${user}` system user and work for Jordan.

            - Home: lights, climate, sensors and automations through the `ha_*` tools.
            - Recipes and meal plans: Mealie's API at `$MEALIE_BASE_URL` with `$MEALIE_API_KEY`.
            - Documents: the `paperless` MCP server.
            - Budget: the shared household budget in Actual through the `actual` command,
              already connected; run `actual --help`. Amounts are integer cents. Filter
              `"is_parent": false` when summing so splits are not counted twice. Commands
              that create, update, delete, close or merge change the real budget: say what
              you will change and get Jordan's go-ahead first.

            Policy blocks SSH, router management, other people's files and other people's
            search. A refused connection or "Permission denied" there is policy, not an outage.
          '';
        };

        cfg =
          (lib.evalModules {
            modules = [
              {
                options = common.sharedOptions {
                  defaultPackage = mine.package;
                  defaultPackageText = "config.services.hermes-agent.package";
                  defaultWorkingDirectory = "${stateDir}/workspace";
                  defaultWorkingDirectoryText = "${stateDir}/workspace";
                };
              }
              {
                enable = true;
                package = common.effectivePackage mine;
                workingDirectory = "${stateDir}/workspace";
                extraPackages = [
                  pkgs.curl
                  pkgs.jq
                  pkgs.chromium
                  llmAgents.agent-browser
                ]
                ++ fromMine [ "actual" ] mine.extraPackages;
                extraPlugins = fromMine [ "homeassistant" ] mine.extraPlugins;
                mcpServers.paperless = mine.mcpServers.paperless;
                environment = {
                  HASS_URL = "http://127.0.0.1:8123";
                  MEALIE_BASE_URL = "http://127.0.0.1:${toString config.services.mealie.port}";
                  inherit (mine.environment) ACTUAL_SERVER_URL FIRECRAWL_API_URL;
                  AGENT_BROWSER_EXECUTABLE_PATH = "${pkgs.chromium}/bin/chromium";
                };
                environmentFiles = [ config.sops.templates."hermes-jordan-env".path ];
                hermesHomeFiles."hindsight/config.json" = builtins.toJSON {
                  mode = "local_external";
                  api_url = "http://127.0.0.1:${toString hindsightProxyPort}";
                  bank_id = "jordan";
                  auto_retain = true;
                  retain_every_n_turns = 5;
                  auto_recall = true;
                  memory_mode = "hybrid";
                };
                settings = {
                  model = {
                    default = "muse-ember-1.1";
                    provider = "opencode-go";
                  };
                  auxiliary = {
                    web_extract = localModel "qwen-3.5-9b";
                    title_generation = localModel "qwen-3.5-4b";
                    profile_describer = localModel "qwen-3.5-4b";
                  };
                  memory = {
                    memory_enabled = true;
                    provider = "hindsight";
                    user_profile_enabled = true;
                  };
                  plugins.enabled = [ "homeassistant" ];
                  skills.external_dirs = [ "${skills}" ];
                  browser.executable_path = lib.getExe pkgs.chromium;
                  security.allow_private_urls = true;
                  terminal.backend = "local";
                  web = {
                    search_backend = "firecrawl";
                    extract_backend = "firecrawl";
                    crawl_backend = "firecrawl";
                  };
                  stt = {
                    enabled = true;
                    provider = "openai";
                    openai = localEndpoint // {
                      model = "fluid-speech-pro-clean";
                    };
                  };
                  tts = {
                    provider = "openai";
                    openai = localEndpoint // {
                      model = "kokoro-82m";
                      voice = "af_heart";
                    };
                  };
                  telemetry.shared_metrics = {
                    enabled = false;
                    send = false;
                  };
                  webapp = {
                    enabled = true;
                    host = "127.0.0.1";
                    port = webappPort;
                    public_url = publicUrl;
                  };
                };
              }
              (
                { config, ... }:
                {
                  settings.mcp_servers = common.mcpServersToConfig config.mcpServers;
                }
              )
            ];
          }).config;

        package = common.effectivePackage cfg;
        asUser = "${pkgs.util-linux}/bin/setpriv --reuid=${user} --regid=${user} --init-groups ${pkgs.coreutils}/bin/env -C / ";
        restartJordan = [ "${user}.service" ];
      in
      {
        services.nginx.virtualHosts = mkNginxVhost {
          host = "hermes-jordan.${domain}";
          port = webappPort;
          proxyWebsockets = true;
        };

        users.groups.${user} = { };
        users.users.${user} = {
          isSystemUser = true;
          group = user;
          home = stateDir;
          createHome = true;
          shell = pkgs.bashInteractive;
          linger = true;
          packages = cfg.extraPackages;
        };

        systemd.tmpfiles.rules = [
          "d ${stateDir} 0700 ${user} ${user} - -"
          "d ${hermesHome} 0700 ${user} ${user} - -"
          "d ${cfg.workingDirectory} 0700 ${user} ${user} - -"
        ];

        system.activationScripts.hermes-jordan-setup =
          lib.stringAfter
            ([ "users" ] ++ lib.optional (config.system.activationScripts ? setupSecrets) "setupSecrets")
            ''
              install -d -o ${user} -g ${user} -m 0700 ${stateDir}
              ${common.mkStateScript {
                inherit pkgs cfg hermesHome;
                inherit (cfg) workingDirectory;
                owner = "${user}:${user}";
                run = asUser;
                pipeSources = true;
                stateDirs = common.stateSubdirs;
                modes = {
                  config = "0600";
                  env = "0600";
                  managed = "0644";
                  auth = "0600";
                  document = "0600";
                };
              }}
            '';

        systemd.services.hindsight-jordan-proxy = {
          description = "Bank-scoped Hindsight proxy for Jordan";
          wantedBy = [ "multi-user.target" ];
          after = [ "hindsight.service" ];
          serviceConfig = {
            User = "hindsight";
            Group = "hindsight";
            ExecStart = "${lib.getExe hindsightProxy} ${toString hindsightProxyPort} ${toString hindsightPort} jordan";
            Restart = "on-failure";
            RestartSec = 5;
            UMask = "0077";
            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectSystem = "strict";
            ProtectHome = true;
          };
        };

        systemd.services.${user} = {
          description = "Hermes Agent Gateway for Jordan";
          wantedBy = [ "multi-user.target" ];
          after = [
            "network-online.target"
            "nftables.service"
            "linger-users.service"
          ];
          wants = [
            "network-online.target"
            "linger-users.service"
          ];
          requires = [ "nftables.service" ];
          environment = {
            HOME = stateDir;
            LD_LIBRARY_PATH = "/run/opengl-driver/lib";
          }
          // common.processEnvironment { inherit hermesHome; };
          path = common.processPath { inherit pkgs cfg; };
          preStart = ''
            ln -sfn ${hindsightPlugin} ${hermesHome}/plugins/hindsight
            for _ in $(seq 1 50); do
              [ -S "/run/user/$(id -u)/bus" ] && break
              sleep 0.2
            done
          '';
          serviceConfig = {
            User = user;
            Group = user;
            WorkingDirectory = cfg.workingDirectory;
            ExecStart = lib.escapeShellArgs [
              "${package}/bin/hermes"
              "gateway"
            ];
            Restart = "always";
            RestartSec = 5;
            TimeoutStopSec = 210;
            UMask = "0077";
            NoNewPrivileges = true;
            ProtectSystem = "strict";
            PrivateTmp = true;
            ReadWritePaths = [ stateDir ];
            InaccessiblePaths = config.codyos.hermes-agent.inaccessiblePaths ++ [
              "-/mnt"
              mine.stateDir
            ];
          };
        };

        codyos.hermes-agent.egressUsers = [ user ];

        sops = {
          secrets = lib.genAttrs [
            "hermes-jordan-opencode-go-key"
            "hermes-jordan-hass-token"
            "hermes-jordan-mealie-api-key"
            "hermes-jordan-paperless-token"
            "hermes-jordan-webapp-password"
            "hermes-jordan-webapp-secret"
          ] (_: { });
          templates."hermes-jordan-env" = {
            content = ''
              OPENCODE_GO_API_KEY=${config.sops.placeholder."hermes-jordan-opencode-go-key"}
              HASS_TOKEN=${config.sops.placeholder."hermes-jordan-hass-token"}
              MEALIE_API_KEY=${config.sops.placeholder."hermes-jordan-mealie-api-key"}
              PAPERLESS_API_TOKEN=${config.sops.placeholder."hermes-jordan-paperless-token"}
              ACTUAL_PASSWORD=${config.sops.placeholder."actual-budget-mcp-password"}
              ACTUAL_SYNC_ID=${config.sops.placeholder."actual-budget-mcp-sync-id"}
              FIRECRAWL_API_KEY=${config.sops.placeholder.firecrawl-api-key}
              HERMES_DASHBOARD_BASIC_AUTH_USERNAME=jordan
              HERMES_DASHBOARD_BASIC_AUTH_PASSWORD=${config.sops.placeholder."hermes-jordan-webapp-password"}
              HERMES_DASHBOARD_BASIC_AUTH_SECRET=${config.sops.placeholder."hermes-jordan-webapp-secret"}
            '';
            restartUnits = restartJordan;
          };
        };

        services.restic.backups.nas-files.exclude = map (suffix: "${hermesHome}/${suffix}") [
          "audio_cache"
          "cache"
          "**/*.db"
          "**/*.db-wal"
          "**/*.db-shm"
        ];

        nas.backups.sqlite =
          map
            (rel: {
              name = user;
              source = "${hermesHome}/${rel}";
              filename = rel;
            })
            [
              "state.db"
              "kanban.db"
              "memory_store.db"
              "response_store.db"
              "cron/executions.db"
            ];
        nas.backups.dataDirectories = [
          hermesHome
          cfg.workingDirectory
        ];
      };
  };
}
