{
  den,
  inputs,
  ...
}:
{
  den.aspects.nas.includes = [ den.aspects.hermes-agent ];

  den.aspects.hermes-agent = {
    meta.need = {
      experience = "Hermes works for me across my Google Workspace, notes and past sessions.";
      partOf = "local-ai";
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
        pkgs,
        ...
      }:
      let
        cfg = config.services.hermes-agent;
        site = config.codyos.site;
        system = pkgs.stdenv.hostPlatform.system;
        endpoint = import ./_endpoint.nix;
        hermesHome = "${cfg.stateDir}/.hermes";
        crmDir = "${cfg.stateDir}/crm";
        githubConfigDir = "/run/hermes-github";
        restartHermes = [ "hermes-agent.service" ];
      in
      {
        imports = [ inputs.hermes-agent.nixosModules.default ];

        playbook.workarounds.hermes-patchelf = {
          reason = "Hermes's pm-packages backport a patch onto patchelf 0.15.2; services.hermes-agent.package swaps in patchelfUnstable, which already has the fix.";
          upstream = "https://github.com/NousResearch/hermes-agent/pull/152542";
          reviewBy = "2027-01-15";
          breaks = "Building the Hermes agent package fails because the patch Hermes backports onto patchelf 0.15.2 does not apply.";
          undo = "In modules/ai/hermes-agent/hermes-agent.nix, replace the `package = inputs.hermes-agent.packages.${system}.default.override { pmPackages = ...; };` expression in services.hermes-agent with `inputs.hermes-agent.packages.${system}.default`, dropping the pmPackages override that passes patchelfUnstable into pm-packages.nix.";
          obsolete =
            lib.versionAtLeast inputs.hermes-agent.inputs.nixpkgs.legacyPackages.${system}.patchelf.version
              "0.19.2";
        };

        playbook.workarounds.hermes-control-dir-mode = {
          reason = "The hermes-agent NixOS module provisions stateDir and hermesHome as 2770 for shared-group access, but Hermes's gateway discovery rejects a group-writable control dir when the group has supplementary members, and codyt is in the hermes group. The 2750 tmpfiles and activation overrides run after the module's 2770 ones. Upstream PR #151998 is still open, so obsolete stays false.";
          upstream = "https://github.com/NousResearch/hermes-agent/issues/149586";
          reviewBy = "2027-01-15";
          breaks = "After every rebuild switch or boot, Hermes routines and the hermes CLI fail to reach the gateway with GatewayUnavailableError: Gateway inaccessible: unsafe_control_permissions (/var/lib/hermes/.hermes has mode 2770, writable by another user; chmod go-w /var/lib/hermes/.hermes).";
          undo = "In modules/ai/hermes-agent/hermes-agent.nix, delete the two 2750 tmpfiles entries for cfg.stateDir and hermesHome, delete the system.activationScripts.hermes-agent-home-modes block, and delete this workaround entry.";
        };

        services.hermes-agent = {
          enable = true;
          package = inputs.hermes-agent.packages.${system}.default.override {
            pmPackages = lib.filterAttrs (_: lib.isDerivation) (
              pkgs.unstable.callPackage "${inputs.hermes-agent}/nix/pm-packages.nix" {
                patchelf = pkgs.unstable.patchelfUnstable // {
                  overrideAttrs = _: pkgs.unstable.patchelfUnstable;
                };
              }
            );
          };
          workingDirectory = "${cfg.stateDir}/workspace";
          settings.gateway.media_delivery_allow_dirs = [ cfg.workingDirectory ];
          settings.skills.external_dirs = map (name: "/etc/${name}") (
            lib.filter (lib.hasPrefix "hermes/skills/") (lib.attrNames config.environment.etc)
          );
          extraDependencyGroups = [
            "edge-tts"
            "firecrawl"
            "messaging"
          ];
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
            python3Minimal
          ];
          environment = {
            API_SERVER_ENABLED = "true";
            API_SERVER_HOST = "0.0.0.0";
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
        };

        environment.etc."hermes/skills/cli".source = pkgs.linkFarm "hermes-cli-skills" {
          "tools/crm-cli/SKILL.md" = "${pkgs.crm-cli.src}/skills/SKILL.md";
        };

        systemd.tmpfiles.rules = lib.mkAfter [
          "d ${crmDir} 2770 ${cfg.user} ${cfg.group} - -"
          "d ${githubConfigDir} 0755 root root -"
          "d ${cfg.stateDir} 2750 ${cfg.user} ${cfg.group} - -"
          "d ${hermesHome} 2750 ${cfg.user} ${cfg.group} - -"
        ];

        system.activationScripts.hermes-agent-home-modes =
          lib.stringAfter [ "hermes-agent-setup" ] ''
            chmod 2750 ${cfg.stateDir} ${hermesHome}
          '';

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
                KARAKEEP_API_KEY=${config.sops.placeholder."karakeep-api-key"}
                MEALIE_API_KEY=${config.sops.placeholder."mealie-api-key"}
                HASS_TOKEN=${config.sops.placeholder."hass-token"}
                ${config.sops.placeholder."paperless-ai-env"}
              '';
              restartUnits = restartHermes;
            };
            "hermes-agent-env" = {
              content = config.sops.placeholder."hermes";
              restartUnits = restartHermes;
            };
            "hermes-dashboard-env" = {
              content = config.sops.placeholder."hermes-dashboard";
              restartUnits = restartHermes;
            };
          };
        };

        users.users.${site.user.name}.extraGroups = [ cfg.group ];

        networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
          endpoint.port
          9119
        ];

        services.restic.backups.nas-files.exclude =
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
        nas.backups.dataDirectories = [
          hermesHome
          "${cfg.stateDir}/cognitive-assistant"
          cfg.workingDirectory
        ];
      };
  };
}
