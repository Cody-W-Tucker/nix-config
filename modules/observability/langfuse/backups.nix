{
  den.aspects.langfuse.nixos =
    { pkgs, ... }:

    let
      jobs = [
        "langfuse-postgres-backup"
        "langfuse-clickhouse-backup"
      ];
      units = map (job: "${job}.service") jobs;
      backup = db: description: serviceConfig: {
        inherit description;
        after = [
          "docker-${db}.service"
          "mnt-backup-backups.mount"
        ];
        requires = [ "mnt-backup-backups.mount" ];
        path = [
          pkgs.docker
          pkgs.coreutils
        ];
        unitConfig.ConditionPathIsMountPoint = "/mnt/backup/backups";
        serviceConfig = {
          Type = "oneshot";
          ExecStartPre = "${pkgs.coreutils}/bin/install -d -m 0700 /mnt/backup/backups/langfuse";
          ExecStart = pkgs.writeShellScript "langfuse-${db}-backup" (builtins.readFile ./langfuse-${db}.sh);
        }
        // serviceConfig;
      };
    in
    {
      nas.backups.units = units;

      systemd.services = {
        restic-backups-nas-files.unitConfig = {
          After = units;
          Requires = units;
        };
        langfuse-postgres-backup = backup "postgres" "Create a consistent Langfuse PostgreSQL dump" {
          UMask = "0077";
        };
        langfuse-clickhouse-backup =
          backup "clickhouse" "Create a consistent Langfuse ClickHouse backup"
            { };
      };

      services.restic.backups.nas-files.paths = [
        "/mnt/appdata/langfuse/minio"
        "/mnt/backup/backups/langfuse"
      ];
    };
}
