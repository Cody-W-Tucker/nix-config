{
  den,
  inputs,
  ...
}:
{
  imports = [
    ./_hermes-cody/budget.nix
    ./_hermes-cody/context.nix
    ./_hermes-cody/desktop.nix
    ./_hermes-cody/egress.nix
    ./_hermes-cody/homelab.nix
    ./_hermes-cody/plugins.nix
    ./_hermes-cody/reading.nix
    ./_hermes-cody/settings.nix
  ];

  den.aspects.agents.includes = [ den.aspects.hermes-cody ];

  den.aspects.hermes-cody = {
    meta.need = {
      experience = "I ask Hermes from the desktop app or Discord, and it runs scheduled jobs and client work across my Google Workspace, notes and past sessions.";
      partOf = "agents";
      servedBy = [
        "services.hermes-agent"
        "systemd.services.hermes-deja-mcp"
        "systemd.services.hermes-gws-token"
        "systemd.timers.hermes-gws-token"
        "home-manager.users.codyt.systemd.user.services.qmd-mcp"
        "home-manager.users.codyt.home.packages.qmd"
        "home-manager.users.codyt.home.packages.crm-cli"
        "home-manager.users.codyt.home.packages.gws"
      ];
    };

    includes = [ den.aspects.google-workspace.hermes ];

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
        cfg = config.services.hermes-agent;
        system = pkgs.stdenv.hostPlatform.system;
        endpoint = import ./_hermes-cody-endpoint.nix;
        hermesHome = "${cfg.stateDir}/.hermes";
        crmDir = "${cfg.stateDir}/crm";
        githubConfigDir = "/run/hermes-github";
        restartHermes = [ "hermes-agent.service" ];
      in
      {
        imports = [
          inputs.hermes-agent.nixosModules.default
          {
            options.codyos.hermes-agent.extraPythonPackages = lib.mkOption {
              type = lib.types.listOf lib.types.package;
              default = [ ];
              description = "Python packages added to the Hermes venv through services.hermes-agent.package, so every consumer shares one package evaluation.";
            };
          }
        ];

        playbook.workarounds.hermes-patchelf = {
          reason = "Hermes's pm-packages wrap patchelf in patchelfFixed, which backports NixOS/patchelf#672; nixpkgs' patchelf 0.19.3 already contains it, so the patch no longer applies. services.hermes-agent.package swaps in patchelfUnstable, whose overrideAttrs ignores the backport. Obsolete once pm-packages.nix, given nixpkgs' own patchelf, no longer adds that patch.";
          upstream = "https://github.com/NousResearch/hermes-agent/pull/152542";
          reviewBy = "2027-01-15";
          breaks = "Building the Hermes agent package fails because the patchelf patch Hermes backports does not apply.";
          undo = "In modules/agents/hermes-cody.nix, delete the `pmPackages = ...;` argument from the `inputs.hermes-agent.packages.${system}.default.override { ... }` expression in services.hermes-agent.package, dropping the override that passes patchelfUnstable into pm-packages.nix and keeping extraDependencyGroups and extraPythonPackages.";
          obsolete =
            !lib.any
              (dep: lib.any (patch: lib.hasInfix "header-load-overlap" (patch.name or "")) (dep.patches or [ ]))
              (pkgs.unstable.callPackage "${inputs.hermes-agent}/nix/pm-packages.nix" { })
              .python.nativeBuildInputs;
        };

        sops = {
          secrets = lib.genAttrs [
            "hermes"
            "hermes-github-token"
            "opencode-api-key"
            "karakeep-api-key"
            "paperless-ai-env"
            "mealie-api-key"
            "hass-token"
            "hermes-dashboard"
            "hermes-peer-jordan-key"
          ] (_: { });

          templates = {
            "hermes-github-hosts" = {
              path = "${githubConfigDir}/hosts.yml";
              owner = "root";
              inherit (cfg) group;
              mode = "0440";
              content = ''
                github.com:
                  user: Cody-W-Tucker
                  oauth_token: "${config.sops.placeholder."hermes-github-token"}"
              '';
              restartUnits = restartHermes;
            };
            "hermes-env" = {
              content = ''
                OPENCODE_GO_API_KEY=${config.sops.placeholder."opencode-api-key"}
                OPENCODE_PASSWORD=${config.sops.placeholder."opencode-password"}
                OPENCODE_SERVER_PASSWORD=${config.sops.placeholder."opencode-password"}
                KARAKEEP_API_KEY=${config.sops.placeholder."karakeep-api-key"}
                MEALIE_API_KEY=${config.sops.placeholder."mealie-api-key"}
                HASS_TOKEN=${config.sops.placeholder."hass-token"}
                ${config.sops.placeholder."paperless-ai-env"}
              '';
              restartUnits = restartHermes;
            };
            "hermes-agent-env" = {
              content = ''
                ${config.sops.placeholder."hermes"}
                HERMES_PEER_JORDAN_KEY=${config.sops.placeholder."hermes-peer-jordan-key"}
              '';
              restartUnits = restartHermes;
            };
            "hermes-dashboard-env" = {
              content = config.sops.placeholder."hermes-dashboard";
              restartUnits = restartHermes;
            };
          };
        };

        services = {
          hermes-agent = {
            enable = true;
            package = inputs.hermes-agent.packages.${system}.default.override {
              version = (lib.importTOML "${inputs.hermes-agent}/pyproject.toml").project.version;
              pmPackages = lib.filterAttrs (_: lib.isDerivation) (
                pkgs.unstable.callPackage "${inputs.hermes-agent}/nix/pm-packages.nix" {
                  patchelf = pkgs.unstable.patchelfUnstable // {
                    overrideAttrs = _: pkgs.unstable.patchelfUnstable;
                  };
                }
              );
              extraDependencyGroups = [
                "edge-tts"
                "firecrawl"
                "messaging"
              ];
              inherit (config.codyos.hermes-agent) extraPythonPackages;
            };
            workingDirectory = "${cfg.stateDir}/workspace";
            settings = {
              bot_peers.jordan.url = "http://127.0.0.1:${toString endpoint.jordanApiPort}";
              webapp.public_url = "https://hermes-cody.${domain}";
              gateway.media_delivery_allow_dirs = [ cfg.workingDirectory ];
              skills.external_dirs = map (name: "/etc/${name}") (
                lib.filter (lib.hasPrefix "hermes/skills/") (lib.attrNames config.environment.etc)
              );
            };
            extraPackages = with pkgs; [
              binutils
              chromium
              inputs.llm-agents.packages.${system}.agent-browser
              crm-cli
              curl
              ffmpeg
              gh
              glibc.bin
              jq
              libopus
              nix
              unstable.opencode
              python3Minimal
            ];
            environment = {
              API_SERVER_ENABLED = "true";
              API_SERVER_HOST = "127.0.0.1";
              API_SERVER_PORT = toString endpoint.port;
              AGENT_BROWSER_EXECUTABLE_PATH = "${pkgs.chromium}/bin/chromium";
              VOICE_TOOLS_OPENAI_KEY = "local-only";
              MEALIE_BASE_URL = "http://127.0.0.1:${toString config.services.mealie.port}";
              GH_CONFIG_DIR = githubConfigDir;
            };
            environmentFiles = map (name: config.sops.templates.${name}.path) [
              "hermes-env"
              "hermes-agent-env"
              "hermes-dashboard-env"
            ];
          };

          nginx.virtualHosts = mkNginxVhost {
            host = "hermes-cody.${domain}";
            port = cfg.settings.webapp.port;
            proxyWebsockets = true;
          };

          restic.backups.nas-files.exclude =
            map (suffix: "${hermesHome}/${suffix}") [
              "audio_cache"
              "cache"
              "**/*.db"
              "**/*.db-wal"
              "**/*.db-shm"
              "**/*.sqlite"
              "**/*.sqlite-wal"
              "**/*.sqlite-shm"
            ]
            ++ map (profile: "/mnt/backup/backups/hermes/profiles/${profile}") [
              "builder"
              "research"
              "tmv-sales"
            ];
        };

        codyos.hermes-agent.services = {
          local-models = {
            use = "Cody's local language, speech and embedding models (OpenAI-compatible).";
            via = "`http://127.0.0.1:8081/v1`";
          };
          mealie = {
            use = "Cody's recipes and meal plans.";
            via = "its API at `$MEALIE_BASE_URL` with `$MEALIE_API_KEY`";
          };
          github = {
            use = "Cody's GitHub issues and pull requests; `/etc/nixos` is the read-only CodyOS checkout.";
            via = "the `gh` command";
          };
          crm = {
            use = "Cody's contacts and client relationships.";
            via = "the `crm` command";
          };
          opencode = {
            use = "Dispatch coding work to Cody's OpenCode server.";
            via = "`opencode --server http://127.0.0.1:4096 run` with `$OPENCODE_PASSWORD`";
          };
        };

        environment.etc."hermes/skills/cli".source = pkgs.linkFarm "hermes-cli-skills" {
          "tools/crm-cli/SKILL.md" = "${pkgs.crm-cli.src}/skills/SKILL.md";
        };

        systemd.tmpfiles.rules = [
          "d ${crmDir} 2770 ${cfg.user} ${cfg.group} - -"
          "d ${githubConfigDir} 0755 root root -"
        ];

        systemd.services.hermes-agent = {
          environment = {
            CRM_DB = "${crmDir}/crm.db";
            GIT_CONFIG_COUNT = "1";
            GIT_CONFIG_KEY_0 = "safe.directory";
            GIT_CONFIG_VALUE_0 = "/etc/nixos";
            LD_LIBRARY_PATH = lib.concatStringsSep ":" [
              "/run/opengl-driver/lib"
              "/run/current-system/sw/lib"
              (lib.makeLibraryPath [ pkgs.libopus ])
            ];
          };
          serviceConfig.TimeoutStopSec = lib.mkDefault 210;
        };

        nas.backups.sqlite = [
          {
            name = "hermes";
            source = "${crmDir}/crm.db";
            filename = "crm/crm.db";
          }
        ]
        ++
          map
            (rel: {
              name = "hermes";
              source = "${hermesHome}/${rel}";
              filename = rel;
            })
            [
              "state.db"
              "kanban.db"
              "shared-state.db"
              "memory_store.db"
              "projects.db"
              "response_store.db"
              "runs_idempotency.db"
              "verification_evidence.db"
              "cron/executions.db"
              "cron/notepad.db"
            ];

        services.restic.backups.nas-files.paths = [
          hermesHome
          "${cfg.stateDir}/cognitive-assistant"
          cfg.workingDirectory
        ];
      };
  };
}
