{
  den,
  inputs,
  ...
}:
{
  den.aspects.agents = {
    meta.need = "An always-on personal agent has my context, learns how I like to work and helps me manage my life.";
    includes = [ den.aspects.hermes ];
  };

  den.aspects.hermes.nixos =
    {
      config,
      lib,
      mkNginxVhost,
      pkgs,
      ...
    }:
    let
      inherit (config.codyos.site) domain;
      common = import "${inputs.hermes-agent}/nix/moduleCommon.nix" { inherit lib; };
      mine = config.services.hermes-agent;
      inherit (pkgs.stdenv.hostPlatform) system;
      llmAgents = inputs.llm-agents.packages.${system};
      patchelf = import ./_patchelf.nix { inherit inputs pkgs; };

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
      voiceSettings = {
        stt = {
          provider = "openai";
          openai = localEndpoint // {
            model = "fluid-speech-pro-clean";
          };
        };
        tts = {
          provider = "openai";
          openai = localEndpoint // {
            model = "kokoro-82m";
          };
        };
      };
      defaultSettings = voiceSettings // {
        auxiliary = {
          title_generation = localModel "qwen-3.5-4b";
          profile_describer = localModel "qwen-3.5-4b";
        };
        security.allow_private_urls = true;
        memory.provider = "hindsight";
        web.extract_backend = "firecrawl";
        browser.executable_path = lib.getExe pkgs.chromium;
        telemetry.shared_metrics = {
          enabled = false;
          send = false;
        };
        webapp = {
          enabled = true;
          host = "127.0.0.1";
        };
      };
      hindsightPlugin = pkgs.runCommand "hermes-plugin-hindsight" { } ''
        cp -R ${llmAgents.hindsight.src}/hindsight-integrations/hermes "$out"
      '';

      sharedPackages = [
        pkgs.curl
        pkgs.jq
        pkgs.chromium
        llmAgents.agent-browser
      ];
      sqliteBackups = [
        "state.db"
        "kanban.db"
        "projects.db"
        "cron/executions.db"
      ];
      hermesHome = gateway: "${gateway.stateDir}/.hermes";
      workspace = gateway: "${gateway.stateDir}/workspace";
      publicHost = gateway: "${gateway.subdomain}.${domain}";
      gatewaySettings =
        gateway:
        lib.recursiveUpdate defaultSettings {
          webapp = {
            port = gateway.webappPort;
            public_url = "https://${publicHost gateway}";
          };
        };
      gatewayEnvironment = gateway: {
        API_SERVER_ENABLED = "true";
        API_SERVER_HOST = "127.0.0.1";
        API_SERVER_PORT = toString gateway.apiPort;
        AGENT_BROWSER_EXECUTABLE_PATH = "${pkgs.chromium}/bin/chromium";
      };
      gatewayHomeFiles = gateway: {
        "hindsight/config.json" = builtins.toJSON (
          {
            mode = "local_external";
            api_url = "http://127.0.0.1:8888";
            auto_retain = true;
            retain_every_n_turns = 5;
            auto_recall = true;
            memory_mode = "hybrid";
          }
          // gateway.hindsight
        );
      };
      linkHindsight = gateway: "ln -sfn ${hindsightPlugin} ${hermesHome gateway}/plugins/hindsight";

      gatewayModule =
        { name, config, ... }:
        {
          options = {
            user = lib.mkOption {
              type = lib.types.str;
              default = name;
            };
            stateDir = lib.mkOption {
              type = lib.types.str;
              default = "/var/lib/${config.user}";
            };
            subdomain = lib.mkOption {
              type = lib.types.str;
              default = name;
            };
            webappPort = lib.mkOption {
              type = lib.types.port;
            };
            apiPort = lib.mkOption {
              type = lib.types.port;
            };
            hindsight = lib.mkOption {
              type = lib.types.submodule {
                options.bank_id = lib.mkOption {
                  type = lib.types.nonEmptyStr;
                  description = "The Hindsight bank this gateway recalls from and retains to.";
                };
                freeformType = lib.types.attrsOf lib.types.anything;
              };
              description = "Hindsight plugin settings on top of the shared ones.";
            };
            extraSqliteBackups = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
            };
          };
        };

      instanceModule =
        { name, ... }:
        {
          options = {
            description = lib.mkOption {
              type = lib.types.str;
              default = "Hermes Agent Gateway (${name})";
            };
            extraPackages = lib.mkOption {
              type = lib.types.listOf lib.types.package;
              default = [ ];
            };
            extraPlugins = lib.mkOption {
              type = lib.types.listOf lib.types.package;
              default = [ ];
            };
            mcpServers = lib.mkOption {
              type = lib.types.attrsOf lib.types.anything;
              default = { };
            };
            environment = lib.mkOption {
              type = lib.types.attrsOf lib.types.str;
              default = { };
            };
            environmentFiles = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
            };
            hermesHomeFiles = lib.mkOption {
              type = lib.types.attrsOf lib.types.str;
              default = { };
            };
            settings = lib.mkOption {
              type = lib.types.attrsOf lib.types.anything;
              default = { };
            };
            extraInaccessiblePaths = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [
                "-/mnt"
                mine.stateDir
              ];
            };
          };
        };

      evalInstance =
        name: inst:
        let
          inherit (inst) user stateDir;
          cfg =
            (lib.evalModules {
              modules = [
                {
                  options = common.sharedOptions {
                    defaultPackage = mine.package;
                    defaultPackageText = "config.services.hermes-agent.package";
                    defaultWorkingDirectory = workspace inst;
                    defaultWorkingDirectoryText = workspace inst;
                  };
                }
                {
                  enable = true;
                  package = common.effectivePackage mine;
                  workingDirectory = workspace inst;
                  extraPackages = sharedPackages ++ inst.extraPackages;
                  environment = gatewayEnvironment inst // inst.environment;
                  inherit (inst) extraPlugins mcpServers environmentFiles;
                  hermesHomeFiles = inst.hermesHomeFiles // gatewayHomeFiles inst;
                  settings = lib.recursiveUpdate (gatewaySettings inst) inst.settings;
                }
                (
                  { config, ... }:
                  {
                    settings.mcp_servers = common.mcpServersToConfig config.mcpServers;
                  }
                )
              ];
            }).config;
        in
        {
          inherit
            name
            inst
            user
            stateDir
            cfg
            ;
          hermesHome = hermesHome inst;
          package = common.effectivePackage cfg;
          asUser = "${pkgs.util-linux}/bin/setpriv --reuid=${user} --regid=${user} --init-groups ${pkgs.coreutils}/bin/env -C / ";
        };

      evaluated = lib.mapAttrs evalInstance config.codyos.hermes.instances;
      instList = lib.attrValues evaluated;
      inherit (config.codyos.hermes) main;
      gateways = [ main ] ++ map (e: e.inst) instList;
    in
    {
      imports = [ inputs.hermes-agent.nixosModules.default ];

      options.codyos = {
        hermes = {
          main = lib.mkOption {
            type = lib.types.submodule gatewayModule;
            description = "Cody's gateway, which runs from upstream's services.hermes-agent.";
          };
          instances = lib.mkOption {
            type = lib.types.attrsOf (
              lib.types.submodule {
                imports = [
                  gatewayModule
                  instanceModule
                ];
              }
            );
            default = { };
            description = "Further gateways, each under its own system user.";
          };
        };
        hermes-agent = {
          extraPythonPackages = lib.mkOption {
            type = lib.types.listOf lib.types.package;
            default = [ ];
            description = "Python packages added to the Hermes venv through services.hermes-agent.package, so every consumer shares one package evaluation.";
          };
          inaccessiblePaths = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            readOnly = true;
            default = [
              "/home"
              "/root"
              "-/mnt/backup/backups"
              "-/mnt/appdata"
              "-/run/tailscale"
              "-/run/nscd"
              "-/run/ssh-unix-local"
              "-/run/postgresql"
              "-/run/docker.sock"
            ];
            description = "Paths every Hermes unit hides with InaccessiblePaths.";
          };
        };
      };

      config = {
        playbook.workarounds.hermes-patchelf = patchelf.workaround // {
          breaks = "Building the Hermes agent package fails because the patchelf patch Hermes backports does not apply.";
        };

        users.groups = lib.mapAttrs' (_: e: lib.nameValuePair e.user { }) evaluated;

        users.users = lib.mapAttrs' (
          _: e:
          lib.nameValuePair e.user {
            isSystemUser = true;
            group = e.user;
            home = e.stateDir;
            createHome = true;
            shell = pkgs.bashInteractive;
            linger = true;
            packages = e.cfg.extraPackages;
          }
        ) evaluated;

        system.activationScripts = lib.mapAttrs' (
          name: e:
          lib.nameValuePair "${name}-setup" (
            lib.stringAfter
              ([ "users" ] ++ lib.optional (config.system.activationScripts ? setupSecrets) "setupSecrets")
              ''
                install -d -o ${e.user} -g ${e.user} -m 0700 ${e.stateDir}
                ${common.mkStateScript {
                  inherit pkgs;
                  inherit (e) cfg hermesHome;
                  inherit (e.cfg) workingDirectory;
                  owner = "${e.user}:${e.user}";
                  run = e.asUser;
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
                ${e.asUser}chmod 0700 ${
                  lib.escapeShellArgs (
                    [
                      e.hermesHome
                      e.cfg.workingDirectory
                    ]
                    ++ map (d: "${e.hermesHome}/${d}") common.stateSubdirs
                  )
                }
              ''
          )
        ) evaluated;

        systemd.services =
          lib.mapAttrs (_: e: {
            inherit (e.inst) description;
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
              LD_LIBRARY_PATH = "/run/opengl-driver/lib";
            }
            // common.processEnvironment { inherit (e) hermesHome; };
            path = common.processPath {
              inherit pkgs;
              inherit (e) cfg;
            };
            preStart = ''
              ${linkHindsight e.inst}
              for _ in $(seq 1 50); do
                [ -S "/run/user/$(id -u)/bus" ] && break
                sleep 0.2
              done
            '';
            serviceConfig = {
              User = e.user;
              Group = e.user;
              WorkingDirectory = e.cfg.workingDirectory;
              ExecStart = lib.escapeShellArgs [
                "${e.package}/bin/hermes"
                "gateway"
              ];
              Restart = "always";
              RestartSec = 5;
              TimeoutStopSec = 210;
              UMask = "0077";
              NoNewPrivileges = true;
              ProtectSystem = "strict";
              PrivateTmp = true;
              ReadWritePaths = [ e.stateDir ];
              InaccessiblePaths = config.codyos.hermes-agent.inaccessiblePaths ++ e.inst.extraInaccessiblePaths;
            };
          }) evaluated
          // {
            hermes-agent = {
              after = [ "nftables.service" ];
              requires = [ "nftables.service" ];
              preStart = linkHindsight main;
              serviceConfig = {
                TimeoutStopSec = 210;
                InaccessiblePaths = config.codyos.hermes-agent.inaccessiblePaths;
              };
            };
          };

        codyos.hermes.main = { inherit (mine) user stateDir; };
        codyos.hermes-agent.egressUsers = map (gateway: gateway.user) gateways;

        services = {
          hermes-agent = {
            enable = true;
            package = inputs.hermes-agent.packages.${system}.default.override {
              version = (lib.importTOML "${inputs.hermes-agent}/pyproject.toml").project.version;
              inherit (patchelf) pmPackages;
              inherit (config.codyos.hermes-agent) extraPythonPackages;
            };
            settings = gatewaySettings main;
            environment = gatewayEnvironment main;
            hermesHomeFiles = gatewayHomeFiles main;
            extraPackages = sharedPackages;
          };

          nginx.virtualHosts = lib.mkMerge (
            map (
              gateway:
              mkNginxVhost {
                host = publicHost gateway;
                port = gateway.webappPort;
                proxyWebsockets = true;
              }
            ) gateways
          );

          restic.backups.nas-files = {
            paths = lib.concatMap (gateway: [
              (hermesHome gateway)
              (workspace gateway)
            ]) gateways;
            exclude = lib.concatMap (
              gateway:
              map (suffix: "${hermesHome gateway}/${suffix}") [
                "audio_cache"
                "cache"
                "**/*.db"
                "**/*.db-wal"
                "**/*.db-shm"
              ]
            ) gateways;
          };
        };

        nas.backups = {
          sqlite = lib.concatMap (
            gateway:
            map (rel: {
              name = gateway.user;
              source = "${hermesHome gateway}/${rel}";
              filename = rel;
            }) (sqliteBackups ++ gateway.extraSqliteBackups)
          ) gateways;
          sqliteMatching = lib.concatMap (inst: [
            {
              name = inst.user;
              directory = hermesHome inst;
              pattern = "shared-state.db";
            }
            {
              name = inst.user;
              directory = "${hermesHome inst}/cron";
              pattern = "notepad.db";
            }
          ]) (lib.attrValues config.codyos.hermes.instances);
        };
      };
    };
}
