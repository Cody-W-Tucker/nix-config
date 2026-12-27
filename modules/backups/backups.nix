{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.backups ];

  den.aspects.backups = {
    meta.need = "If I delete something, or a disk or database dies, last night's copies on the NAS bring back everything but the media library.";

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:

      let
        repository = "/mnt/backup/backups/restic";
        passwordFile = config.sops.secrets."restic-nas-password".path;

        cfg = config.nas.backups;

        fixedHostData = [
          "/mnt/projects"
          "/mnt/knowledge"
          "/var/lib/acme"
          "/mnt/backup/backups/postgresql"
        ];

        stagedDirs = lib.unique (map (s: "/mnt/backup/backups/${s.name}") cfg.sqlite);

        sqlitePrepare = pkgs.writeShellScript "restic-sqlite-prepare" (
          ''
            set -eu
            umask 077
          ''
          + lib.concatMapStringsSep "\n" (
            s:
            let
              destDir = "/mnt/backup/backups/${s.name}";
              dest = "${destDir}/${s.filename}";
              destTmp = "${dest}.in-progress";
              sqliteFileArg = "'${lib.replaceStrings [ "'" ] [ "''" ] destTmp}'";
              dotCommand = ".backup ${sqliteFileArg}";
            in
            ''
              ${pkgs.coreutils}/bin/install -d -m 0700 ${lib.escapeShellArg destDir} ${lib.escapeShellArg (dirOf dest)}
              if [ ! -f ${lib.escapeShellArg s.source} ]; then
                printf 'restic-sqlite-prepare: error: %s missing, refusing to back up %s/%s\n' ${lib.escapeShellArg s.source} ${lib.escapeShellArg s.name} ${lib.escapeShellArg s.filename} >&2
                exit 1
              fi
              ${pkgs.sqlite}/bin/sqlite3 ${lib.escapeShellArg s.source} ${lib.escapeShellArg dotCommand}
              ${pkgs.coreutils}/bin/mv -f ${lib.escapeShellArg destTmp} ${lib.escapeShellArg dest}
              ${pkgs.coreutils}/bin/chmod 0600 ${lib.escapeShellArg dest}
            ''
          ) cfg.sqlite
        );
      in
      {
        codyos.escalate = {
          handledUnits = [ "(restic-backups-nas-files|postgresqlBackup)[.]service" ];
          problems =
            let
              failed = ''node_systemd_unit_state{state="failed", name=~"(restic-backups-nas-files|postgresqlBackup)[.]service"} == 1'';
              task = "If the backup needs rerunning after the fix, give me the command.";
            in
            {
              backup-failed = {
                when = "max by (host) (${failed})";
                message = ''Last night's NAS backup failed. No new snapshot was saved{{ with query "(time() - max(restic_backup_timestamp)) / 3600" }}, so the latest one is {{ . | first | value | printf "%.0f" }} hours old{{ end }}.'';
                inherit task;
              };
              backup-overdue = {
                when = "(time() - max by (host) (restic_backup_timestamp)) / 3600 > 30 unless on (host) ${failed}";
                message = ''The NAS has not backed up lately. The latest snapshot is {{ $value | printf "%.0f" }} hours old, and no backup job reported a failure.'';
                inherit task;
              };
              backup-unknown = {
                when = ''absent(restic_backup_timestamp{host="${config.networking.hostName}"})'';
                for = "3h";
                message = "NAS backups have stopped reporting. Nobody can tell whether last night's snapshot exists.";
                inherit task;
              };
            };
        };

        sops.secrets."restic-nas-password" = { };

        services = {
          restic.backups.nas-files = {
            initialize = true;
            inherit passwordFile repository;
            paths = fixedHostData ++ stagedDirs;
            exclude = [ "*.in-progress" ];
            backupPrepareCommand = "${sqlitePrepare}";
            timerConfig.OnCalendar = "*-*-* 05:00:00";
            pruneOpts = [
              "--keep-daily 7"
              "--keep-weekly 4"
              "--keep-monthly 6"
            ];
          };

          postgresqlBackup = {
            enable = true;
            backupAll = true;
            compression = "zstd";
            location = "/mnt/backup/backups/postgresql";
            startAt = [ ];
          };

          sanoid = {
            enable = true;
            templates.backup = {
              autosnap = true;
              autoprune = true;
              hourly = 0;
              daily = 7;
              weekly = 4;
              monthly = 3;
              yearly = 0;
            };
            datasets =
              lib.genAttrs
                [
                  "backup/photos"
                  "backup/documents"
                  "backup/Share"
                  "backup/backups"
                ]
                (_: {
                  useTemplate = [ "backup" ];
                });
          };
        };

        systemd.services = {
          restic-backups-nas-files.unitConfig = {
            After = [ "postgresqlBackup.service" ];
            Requires = [ "postgresqlBackup.service" ];
            ConditionPathIsMountPoint = [
              "/mnt/projects"
              "/mnt/knowledge"
              "/mnt/appdata"
              "/mnt/backup/backups"
            ];
            RequiresMountsFor = [
              "/mnt/projects"
              "/mnt/knowledge"
              "/mnt/appdata"
              repository
            ];
          };

          postgresqlBackup = {
            unitConfig = {
              RequiresMountsFor = "/mnt/backup/backups/postgresql";
              ConditionPathIsMountPoint = "/mnt/backup/backups";
            };
            serviceConfig = {
              ExecStartPre = [
                "+${pkgs.coreutils}/bin/install -d -o postgres -g postgres -m 0700 /mnt/backup/backups/postgresql"
              ];
              UMask = "0077";
            };
          };
        };
      };
  };
}
