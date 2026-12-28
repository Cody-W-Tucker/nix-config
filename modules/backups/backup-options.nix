{
  den.aspects.backups.nixos =
    { lib, ... }:

    {
      options.nas.backups = {
        units = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Systemd unit names (e.g. `restic-backups-nas-files.service`) monitored by the backup-failed alert instead of the generic failed-service alert.";
        };

        sqlite = lib.mkOption {
          type = lib.types.listOf (
            lib.types.submodule {
              options = {
                name = lib.mkOption {
                  type = lib.types.str;
                  description = "Staging directory name under /mnt/backup/backups/<name>/ holding the consistent export.";
                };
                source = lib.mkOption {
                  type = lib.types.str;
                  description = "Live SQLite database file to export with `sqlite3 .backup`. Never backed up directly; only the staged export is a Restic input.";
                };
                filename = lib.mkOption {
                  type = lib.types.str;
                  default = "database.db";
                  description = "Staged export path relative to /mnt/backup/backups/<name>/; may contain subdirectories. Use a non-default value when one service owns several SQLite files (e.g. Hermes mirrors its own layout).";
                };
              };
            }
          );
          default = [ ];
          description = "SQLite databases consistently exported to /mnt/backup/backups/<name>/<filename> by Restic backupPrepareCommand immediately before the Restic run. No dedicated systemd services or timers are created for these entries.";
        };
      };
    };
}
