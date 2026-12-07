{
  den,
  ...
}:
{
  den.aspects = {
    nas.includes = [ den.aspects.hermes-agent ];
    hermes-agent.meta.need = {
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
  };

  den.aspects.hermes-agent = {
    includes = [ den.aspects.google-workspace.hermes ];
    provides.to-users.homeManager.imports = [ ./_bridge ];

    nixos =
      { config, ... }:
      let
        site = config.codyos.site;
        hermesHome = "${config.services.hermes-agent.stateDir}/.hermes";
      in
      {

        imports = [ ./_nixos ];

        users.users.${site.user.name}.extraGroups = [ config.services.hermes-agent.group ];

        networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
          (import ./_endpoint.nix).port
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
            source = "${config.services.hermes-agent.stateDir}/crm/crm.db";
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
          "${config.services.hermes-agent.stateDir}/cognitive-assistant"
          config.services.hermes-agent.workingDirectory
        ];
      };
  };
}
