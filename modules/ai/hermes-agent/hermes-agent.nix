{
  den,
  ...
}:
{
  den.aspects.nas.includes = [ den.aspects.hermes-agent ];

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
        playbook.needs.local-ai = {
          experience = "I chat with local models, and Hermes and my coding agents work for me with memory I can inspect.";
          servedBy = [
            "services.hermes-agent"
            "services.open-webui"
            "services.qdrant"
            "environment.systemPackages.llama-cpp"
            "systemd.services.hindsight"
            "systemd.services.hindsight-db"
            "systemd.services.hindsight-control-plane"
            "systemd.services.hindsight-bank-instructions"
            "services.postgresql"
            "systemd.services.docker-network-langfuse"
            "virtualisation.oci-containers.containers.langfuse-web"
            "virtualisation.oci-containers.containers.langfuse-worker"
            "virtualisation.oci-containers.containers.clickhouse"
            "virtualisation.oci-containers.containers.minio"
            "virtualisation.oci-containers.containers.postgres"
            "virtualisation.oci-containers.containers.redis"
            "systemd.services.langfuse-clickhouse-backup"
            "systemd.services.langfuse-postgres-backup"
            "systemd.services.hermes-deja-mcp"
            "systemd.services.hermes-gws-token"
            "systemd.timers.hermes-gws-token"
          ];
        };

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
