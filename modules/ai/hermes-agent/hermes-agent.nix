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
          backend.mode = "none";
          workingDirectory = "${cfg.stateDir}/workspace";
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

        codyos.hermes-agent = {
          egress.loopbackPorts = [
            8081
            config.services.mealie.port
          ];
          sandbox.binds = [
            {
              src = crmDir;
              readonly = false;
            }
          ];
        };

        environment.etc."hermes/starter-skills/cli".source = pkgs.linkFarm "hermes-cli-starter-skills" {
          "tools/crm-cli/SKILL.md" = "${pkgs.crm-cli.src}/skills/SKILL.md";
        };

        systemd.tmpfiles.rules = [
          "d ${crmDir} 2770 ${cfg.user} ${cfg.group} - -"
          "d ${githubConfigDir} 0755 root root -"
        ];

        systemd.services.hermes-agent = {
          environment = {
            CRM_DB = "${crmDir}/crm.db";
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
            "opencode-password"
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
                OPENCODE_SERVER_PASSWORD=${config.sops.placeholder."opencode-password"}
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
