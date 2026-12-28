{ den, ... }:
{
  den.aspects.backups = {
    meta.need = "If I delete something, or a disk or database dies, last night's copies on the NAS bring back everything but the media library.";
    server.includes = [ den.aspects.restic ];
  };

  den.aspects.restic = {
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

        failedExports = "/run/backup-exports-failed";

        escapePromqlRegex = s: builtins.replaceStrings [ "\\" "\"" ] [ "\\\\" "\\\"" ] (lib.escapeRegex s);

        backupUnits = "(${lib.concatMapStringsSep "|" escapePromqlRegex (lib.unique cfg.units)})";

        fixedHostData = [
          "/mnt/projects"
          "/mnt/knowledge"
          "/var/lib/acme"
          "/mnt/backup/backups/postgresql"
        ];

        stagedDirs = lib.unique (
          map (s: "/mnt/backup/backups/${s.name}") (cfg.sqlite ++ cfg.sqliteMatching)
        );

        sqlitePrepare = pkgs.writeShellScript "restic-sqlite-prepare" (
          ''
            set -u
            umask 077
            rm -f ${failedExports}

            export_or_keep_last_good_copy() {
              local source=$1 directory=$2 file=$3
              ${pkgs.coreutils}/bin/install -d -m 0700 "$directory" "$(${pkgs.coreutils}/bin/dirname "$file")" || return 1
              if [ ! -f "$source" ]; then
                echo "$source is missing" >&2
                return 1
              fi
              ${pkgs.sqlite}/bin/sqlite3 "$source" ".backup '$(printf %s "$file.in-progress" | ${pkgs.gnused}/bin/sed "s/'/'''/g")'" || return 1
              ${pkgs.coreutils}/bin/mv -f "$file.in-progress" "$file" || return 1
              ${pkgs.coreutils}/bin/chmod 0600 "$file"
            }
          ''
          + lib.concatMapStringsSep "\n" (
            s:
            let
              directory = "/mnt/backup/backups/${s.name}";
            in
            ''
              export_or_keep_last_good_copy ${
                lib.escapeShellArgs [
                  s.source
                  directory
                  "${directory}/${s.filename}"
                ]
              } || echo ${lib.escapeShellArg "${s.name}: ${s.source}"} >> ${failedExports}
            ''
          ) cfg.sqlite
          + lib.concatMapStringsSep "\n" (
            s:
            let
              directory = lib.escapeShellArg "/mnt/backup/backups/${s.name}";
            in
            ''

              if [ -d ${lib.escapeShellArg s.directory} ]; then
                for source in ${lib.escapeShellArg s.directory}/${s.pattern}; do
                  [ -f "$source" ] || continue
                  export_or_keep_last_good_copy "$source" ${directory} ${directory}/"''${source##*/}" ||
                    echo ${lib.escapeShellArg s.name}": $source" >> ${failedExports}
                done
                for staged in ${directory}/${s.pattern}; do
                  [ -f "$staged" ] || continue
                  [ -f ${lib.escapeShellArg s.directory}/"''${staged##*/}" ] ||
                    rm -f "$staged" ||
                    echo ${lib.escapeShellArg s.name}": $staged" >> ${failedExports}
                done
              fi
            ''
          ) cfg.sqliteMatching
        );
      in
      {
        nas.backups.units = [
          "restic-backups-nas-files.service"
          "postgresqlBackup.service"
        ];

        codyos.escalate = {
          handledUnits = [
            backupUnits
            "backup-exports[.]service"
          ];
          problems =
            let
              failed = ''node_systemd_unit_state{state="failed", name=~"${backupUnits}"} == 1'';
              task = "If the backup needs rerunning after the fix, give me the command.";
            in
            {
              backup-failed = {
                when = "max by (host) (${failed})";
                message = ''Last night's NAS backup failed. No new snapshot was saved{{ with query "(time() - max(restic_backup_timestamp)) / 3600" }}, so the latest one is {{ . | first | value | printf "%.0f" }} hours old{{ end }}.'';
                inherit task;
              };
              backup-incomplete = {
                when = ''max by (host) (node_systemd_unit_state{state="failed", name="backup-exports.service"}) == 1 and on (host) ((time() - max by (host) (restic_backup_timestamp)) / 3600 < 30) unless on (host) ${failed}'';
                message = "Last night's NAS backup left something out. The snapshot was saved, but at least one app's database could not be copied. The backup holds an older copy of it, if there was one.";
                task = "The skipped databases are listed in the backup-exports log. ${task}";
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
          grafana.provision.dashboards.settings.providers = [
            {
              name = "backups";
              options.path = ./_dashboards;
            }
          ];

          prometheus = {
            exporters.restic = {
              enable = true;
              inherit passwordFile repository;
              listenAddress = "127.0.0.1";
              refreshInterval = 3600;
              user = "root";
              group = "root";
            };
            scrapeConfigs = [
              {
                job_name = "restic";
                static_configs = [
                  {
                    targets = [ "127.0.0.1:${toString config.services.prometheus.exporters.restic.port}" ];
                    labels.host = config.networking.hostName;
                  }
                ];
              }
            ];
          };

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
          prometheus-restic-exporter = {
            unitConfig = {
              ConditionPathIsMountPoint = [ "/mnt/backup/backups" ];
              RequiresMountsFor = [ repository ];
            };
            serviceConfig.DynamicUser = false;
          };

          restic-backups-nas-files.unitConfig = {
            OnSuccess = [ "backup-exports.service" ];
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

          backup-exports = {
            description = "Check that every app database made it into the backup";
            serviceConfig.Type = "oneshot";
            script = ''
              if [ -s ${failedExports} ]; then
                echo "Databases that could not be exported:" >&2
                cat ${failedExports} >&2
                rm -f ${failedExports}
                exit 1
              fi
            '';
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
