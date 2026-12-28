{
  den,
  inputs,
  ...
}:
{
  den.aspects.agents.includes = [ den.aspects.hermes ];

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
      voiceSettings = {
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
      };
      defaultSettings = voiceSettings // {
        auxiliary = {
          web_extract = localModel "qwen-3.5-9b";
          title_generation = localModel "qwen-3.5-4b";
          profile_describer = localModel "qwen-3.5-4b";
        };
        security.allow_private_urls = true;
        terminal.backend = "local";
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

      instanceModule =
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
            description = lib.mkOption {
              type = lib.types.str;
              default = "Hermes Agent Gateway (${name})";
            };
            subdomain = lib.mkOption {
              type = lib.types.str;
              default = name;
            };
            webappPort = lib.mkOption {
              type = lib.types.port;
            };
            hindsightBank = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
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
            sqliteBackups = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [
                "state.db"
                "kanban.db"
                "projects.db"
                "cron/executions.db"
              ];
            };
          };
        };

      evalInstance =
        name: inst:
        let
          inherit (inst) user stateDir;
          hermesHome = "${stateDir}/.hermes";
          publicUrl = "https://${inst.subdomain}.${domain}";
          instanceDefaults = lib.recursiveUpdate defaultSettings (
            {
              webapp = {
                port = inst.webappPort;
                public_url = publicUrl;
              };
            }
            // lib.optionalAttrs (inst.hindsightBank != null) {
              memory = {
                memory_enabled = true;
                provider = "hindsight";
                user_profile_enabled = true;
              };
            }
          );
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
                  inherit (inst)
                    extraPackages
                    extraPlugins
                    mcpServers
                    environment
                    environmentFiles
                    ;
                  hermesHomeFiles =
                    lib.optionalAttrs (inst.hindsightBank != null) {
                      "hindsight/config.json" = builtins.toJSON {
                        mode = "local_external";
                        api_url = "http://127.0.0.1:8888";
                        bank_id = inst.hindsightBank;
                        auto_retain = true;
                        retain_every_n_turns = 5;
                        auto_recall = true;
                        memory_mode = "hybrid";
                      };
                    }
                    // inst.hermesHomeFiles;
                  settings = lib.recursiveUpdate instanceDefaults inst.settings;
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
            hermesHome
            cfg
            ;
          package = common.effectivePackage cfg;
          asUser = "${pkgs.util-linux}/bin/setpriv --reuid=${user} --regid=${user} --init-groups ${pkgs.coreutils}/bin/env -C / ";
        };

      evaluated = lib.mapAttrs evalInstance config.codyos.hermes.instances;
      instList = lib.attrValues evaluated;
    in
    {
      options.codyos.hermes = {
        localModel = lib.mkOption {
          type = lib.types.functionTo (lib.types.attrsOf lib.types.str);
          readOnly = true;
          default = localModel;
        };
        defaultSettings = lib.mkOption {
          type = lib.types.attrsOf lib.types.anything;
          readOnly = true;
          default = defaultSettings;
        };
        hindsightPlugin = lib.mkOption {
          type = lib.types.package;
          readOnly = true;
          default = hindsightPlugin;
        };
        instances = lib.mkOption {
          type = lib.types.attrsOf (lib.types.submodule instanceModule);
          default = { };
        };
      };

      config = lib.mkIf (instList != [ ]) {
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

          systemd.tmpfiles.rules = lib.concatMap (e: [
            "d ${e.stateDir} 0700 ${e.user} ${e.user} - -"
            "d ${e.hermesHome} 0700 ${e.user} ${e.user} - -"
            "d ${e.cfg.workingDirectory} 0700 ${e.user} ${e.user} - -"
          ]) instList;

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
                ''
            )
          ) evaluated;

          systemd.services = lib.mapAttrs (_: e: {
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
              HOME = e.stateDir;
              LD_LIBRARY_PATH = "/run/opengl-driver/lib";
            }
            // common.processEnvironment { inherit (e) hermesHome; };
            path = common.processPath {
              inherit pkgs;
              inherit (e) cfg;
            };
            preStart = ''
              ${lib.optionalString (e.inst.hindsightBank != null) ''
                ln -sfn ${hindsightPlugin} ${e.hermesHome}/plugins/hindsight
              ''}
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
          }) evaluated;

          codyos.hermes-agent.egressUsers = map (e: e.user) instList;

          services = {
            nginx.virtualHosts = lib.mkMerge (
              map (
                e:
                mkNginxVhost {
                  host = "${e.inst.subdomain}.${domain}";
                  port = e.inst.webappPort;
                  proxyWebsockets = true;
                }
              ) instList
            );

            restic.backups.nas-files = {
              paths = lib.concatMap (e: [
                e.hermesHome
                e.cfg.workingDirectory
              ]) instList;
              exclude = lib.concatMap (
                e:
                map (suffix: "${e.hermesHome}/${suffix}") [
                  "audio_cache"
                  "cache"
                  "**/*.db"
                  "**/*.db-wal"
                  "**/*.db-shm"
                ]
              ) instList;
            };
          };

          nas.backups.sqlite = lib.concatMap (
            e:
            map (rel: {
              name = e.user;
              source = "${e.hermesHome}/${rel}";
              filename = rel;
            }) e.inst.sqliteBackups
          ) instList;
        };
    };
}
