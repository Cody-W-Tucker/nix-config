# Backups

The NAS keeps Restic backups and ZFS snapshots on the local backup pool. These are not off-site copies. Losing the NAS can mean losing both the original and its backup.

## Check the last backup

On the NAS, run `systemctl status restic-backups-nas-files.service` to see the result of the 05:00 Restic job. For details, run `journalctl -u restic-backups-nas-files.service`. If the backup pool is not mounted, the job skips the run. The [backup panels](monitoring.md) stay empty while the disk is unmounted.

| What you need back | Where to look |
| --- | --- |
| Projects, Knowledge, Hermes, Karakeep assets, Langfuse objects, Vaultwarden keys and attachments, Agent sessions from both hosts, Interview notes and ledgers | Restic, 7 daily, 4 weekly and 6 monthly snapshots |
| An app database, last night's copy | `/mnt/backup/backups/<app>/` on the NAS |
| An app database, an older night | Restic, under `/mnt/backup/backups/<app>` |
| PostgreSQL databases (Hindsight, Immich, LiteLLM, Miniflux, Dawarich, Horae) | `/mnt/backup/backups/postgresql/all.sql.zstd`, one dump of all databases. It loads whole into an empty PostgreSQL server. |
| Photos, documents or the shared folder | ZFS snapshots on the NAS, 7 daily, 4 weekly and 3 monthly |
| The media library on `/mnt/media` | Not covered by these jobs |

## Bring back files from Restic

Run these on the NAS. `restic-nas-files` is Restic with the repository and password already set.

1. List the snapshots: `sudo restic-nas-files snapshots`.
2. Find a file by name: `sudo restic-nas-files find '<name>'`.
3. Restore into a scratch folder: `sudo restic-nas-files restore latest --target /tmp/restore --include /mnt/projects/<path>`. Use a snapshot ID in place of `latest` for an older night.
4. The files appear under their full path, for example `/tmp/restore/mnt/projects/<path>`. Compare them, then copy back what you need.
5. Delete `/tmp/restore`.

## Bring back an app database

Each app's SQLite database is exported to `/mnt/backup/backups/<app>/` before the 05:00 run. To list each export with its live path, run `nix eval --json .#nixosConfigurations.nas.config.nas.backups.sqlite` in `/etc/nixos`.

1. Stop the app: `sudo systemctl stop <app>`.
2. Move the live database and its `-wal` and `-shm` files to a scratch folder. A leftover `-wal` file damages the restored database.
3. Copy the export to the live path.
4. Give the file the owner the old one had, for example `sudo chown paperless:paperless /var/lib/paperless/db.sqlite3`.
5. Start the app.

For an older night, restore `/mnt/backup/backups/<app>` from Restic first, then copy from `/tmp/restore`.

### Hermes

Hermes keeps its databases in `/var/lib/hermes/.hermes`. Each export in `/mnt/backup/backups/hermes/` has the same relative path, for example `state.db`. Restic stores the other Hermes files under `/var/lib/hermes`; for snapshots from before the system service migration, look under `/home/codyt/.local/share/hermes`.

1. Stop Hermes: `sudo systemctl stop hermes-agent`.
2. Move the live database and its `-wal` and `-shm` files aside.
3. Copy the export to the same path under `/var/lib/hermes/.hermes`. For `crm/crm.db`, use `/var/lib/hermes/crm/crm.db` instead.
4. Run `sudo chown hermes:hermes` on the copied file.
5. Start Hermes: `sudo systemctl start hermes-agent`.

Jordan's Hermes is backed up the same way. Its databases live in `/var/lib/hermes-jordan/.hermes`; exports go to `/mnt/backup/backups/hermes-jordan/`. Restore her databases with `hermes-jordan` and `hermes-jordan:hermes-jordan` in place of `hermes`.

### Langfuse

Langfuse keeps traces in ClickHouse and accounts, projects and settings in Postgres. The 05:00 run replaces `clickhouse.zip` and `postgres.sql` in `/mnt/backup/backups/langfuse/`. For an older night, restore that folder from Restic first.

Before you upgrade either database, start `langfuse-postgres-backup` and `langfuse-clickhouse-backup`, then copy both files to other names. An older ClickHouse cannot read files that a newer one has used, and can look healthy while it shows no data. To undo an upgrade, deploy the old image, then restore.

To restore ClickHouse:

1. Stop Langfuse and ClickHouse: `sudo systemctl stop docker-langfuse-web docker-langfuse-worker docker-clickhouse`.
2. Move the data aside: `sudo mv /mnt/appdata/langfuse/clickhouse /mnt/appdata/langfuse/clickhouse-old`.
3. Create an empty folder: `sudo install -d -o 101 -g 101 -m 0700 /mnt/appdata/langfuse/clickhouse /mnt/appdata/langfuse/clickhouse/backups`.
4. Copy the backup in: `sudo install -o 101 -g 101 -m 0600 /mnt/backup/backups/langfuse/clickhouse.zip /mnt/appdata/langfuse/clickhouse/backups/restore.zip`.
5. Start ClickHouse with `sudo systemctl start docker-clickhouse` and wait 30 seconds. It restarts itself once when the folder is empty.
6. Restore. Without `--enable_full_text_index 1`, this fails with "The text index feature is disabled".

   ```bash
   sudo docker exec clickhouse clickhouse-client --enable_full_text_index 1 --query "RESTORE DATABASE default FROM File('/var/lib/clickhouse/backups/restore.zip') SETTINGS allow_different_database_def=1"
   ```

7. Start Langfuse: `sudo systemctl start docker-langfuse-web docker-langfuse-worker`. Check that old traces open, then delete `restore.zip` and `clickhouse-old`.

To restore Postgres:

1. Stop Langfuse and Postgres: `sudo systemctl stop docker-langfuse-web docker-langfuse-worker docker-postgres`.
2. Move the data aside: `sudo mv /mnt/appdata/langfuse/postgres /mnt/appdata/langfuse/postgres-old`.
3. Create an empty folder: `sudo install -d -o 999 -g 999 -m 0700 /mnt/appdata/langfuse/postgres`.
4. Start Postgres with `sudo systemctl start docker-postgres` and wait 30 seconds.
5. Load the dump: `sudo cat /mnt/backup/backups/langfuse/postgres.sql | sudo docker exec -i postgres psql -U postgres`. The error `role "postgres" already exists` is expected.
6. Start Langfuse: `sudo systemctl start docker-langfuse-web docker-langfuse-worker`. Sign in to check, then delete `postgres-old`.

## Bring back from a ZFS snapshot

Each snapshot is a read-only folder. Only root can open it.

1. List the snapshots: `zfs list -t snapshot -r backup`.
2. List a snapshot's files: `sudo ls /mnt/backup/<dataset>/.zfs/snapshot/<snapshot>/`, for example `/mnt/backup/photos/.zfs/snapshot/zfs-auto-snap_daily-2026-11-22-06h00U/`.
3. Copy the files you need out with `sudo cp`, then give them back their owner.

## Changing it

| To change | Edit |
| --- | --- |
| Restic schedule, repository or ZFS snapshot coverage | [`backups.nix`](../../modules/backups/backups.nix) |
| Backup health reporting | [`backup-health.nix`](../../modules/backups/backup-health.nix) |
| Data backed up for an app | The app's aspect; see the [backup instructions](../../modules/backups/AGENTS.md) |
