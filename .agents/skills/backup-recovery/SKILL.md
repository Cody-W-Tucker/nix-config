---
name: backup-recovery
description: Guide the user through checking or restoring CodyOS backups on the NAS — Restic file restores, SQLite app databases, Hermes, Langfuse ClickHouse and Postgres, and ZFS snapshots.
---

# Backup recovery

The NAS stores Restic backups and ZFS snapshots on `/mnt/backup` (local pool, not off-site). Check the 05:00 Restic job with `systemctl status restic-backups-nas-files.service` and `journalctl -u restic-backups-nas-files.service`.

## Restore files from Restic

Run on the NAS (`restic-nas-files` sets repository and password):

1. List snapshots: `sudo restic-nas-files snapshots`.
2. Find a file: `sudo restic-nas-files find '<name>'`.
3. Restore to a scratch folder: `sudo restic-nas-files restore latest --target /tmp/restore --include /mnt/projects/<path>` (use a snapshot ID instead of `latest` for an older night).
4. Compare and copy back what you need from `/tmp/restore/...`.
5. Delete `/tmp/restore`.

## Restore a SQLite app database

Nightly exports live in `/mnt/backup/backups/<app>/`. List exports and live paths with `nix eval --json .#nixosConfigurations.nas.config.nas.backups.sqlite` and `.#nixosConfigurations.nas.config.nas.backups.sqliteMatching` in `/etc/nixos`. For an older night, restore `/mnt/backup/backups/<app>` from Restic first.

1. Stop the app: `sudo systemctl stop <app>`.
2. Move the live database and its `-wal` and `-shm` files aside (a leftover `-wal` damages the restored database).
3. Copy the export to the live path.
4. Restore ownership, for example `sudo chown paperless:paperless /var/lib/paperless/db.sqlite3`.
5. Start the app: `sudo systemctl start <app>`.

## Restore Actual, Mealie or Home Assistant

These need their database export and their plain files from the same night. Stop the app first, and do the database steps above for each export.

| App | Export in `/mnt/backup/backups/` | Live database | Plain files in Restic |
| --- | --- | --- | --- |
| `actual` | `actual/database.db` | `/var/lib/actual/server-files/account.sqlite` | `/var/lib/actual/user-files` |
| | `actual/group-<id>.sqlite` | `/var/lib/actual/user-files/group-<id>.sqlite` | |
| `mealie` | `mealie/database.db` | `/var/lib/mealie/mealie.db` | `/var/lib/mealie/{groups,recipes,templates,users}` |
| `home-assistant` | `home-assistant/database.db` | `/var/lib/hass/home-assistant_v2.db` | `/var/lib/hass` |
| | `home-assistant/zigbee.db` | `/var/lib/hass/zigbee.db` | |

`actual` and `mealie` run under a user systemd creates at start: give restored files the owner their folder already has. Home Assistant files belong to `hass:hass`.

## Restore Hermes or Jordan's Hermes

Hermes databases live in `/var/lib/hermes/.hermes` (except `crm/crm.db` at `/var/lib/hermes/crm/crm.db`); exports live in `/mnt/backup/backups/hermes/`. Jordan's Hermes uses `/var/lib/hermes-jordan/.hermes`, `/mnt/backup/backups/hermes-jordan/`, service `hermes-jordan`, and owner `hermes-jordan:hermes-jordan`.

1. Stop the service: `sudo systemctl stop hermes-agent` (or `hermes-jordan`).
2. Move the live database and its `-wal` and `-shm` files aside.
3. Copy the export to the live path.
4. Restore ownership: `sudo chown hermes:hermes <file>` (or `hermes-jordan:hermes-jordan`).
5. Start the service: `sudo systemctl start hermes-agent` (or `hermes-jordan`).

## Restore Langfuse

Nightly exports overwrite `/mnt/backup/backups/langfuse/clickhouse.zip` and `postgres.sql`. Before upgrading either image, start `langfuse-postgres-backup` and `langfuse-clickhouse-backup` and copy both files aside (an older ClickHouse cannot read files opened by a newer version).

### ClickHouse

1. Stop services: `sudo systemctl stop docker-langfuse-web docker-langfuse-worker docker-clickhouse`.
2. Move data aside: `sudo mv /mnt/appdata/langfuse/clickhouse /mnt/appdata/langfuse/clickhouse-old`.
3. Create empty folders: `sudo install -d -o 101 -g 101 -m 0700 /mnt/appdata/langfuse/clickhouse /mnt/appdata/langfuse/clickhouse/backups`.
4. Copy backup: `sudo install -o 101 -g 101 -m 0600 /mnt/backup/backups/langfuse/clickhouse.zip /mnt/appdata/langfuse/clickhouse/backups/restore.zip`.
5. Start ClickHouse (`sudo systemctl start docker-clickhouse`) and wait 30 seconds while it initializes.
6. Run the restore:

   ```bash
   sudo docker exec clickhouse clickhouse-client --enable_full_text_index 1 --query "RESTORE DATABASE default FROM File('/var/lib/clickhouse/backups/restore.zip') SETTINGS allow_different_database_def=1"
   ```

7. Start Langfuse (`sudo systemctl start docker-langfuse-web docker-langfuse-worker`), verify old traces open, then delete `restore.zip` and `clickhouse-old`.

### Postgres

1. Stop services: `sudo systemctl stop docker-langfuse-web docker-langfuse-worker docker-postgres`.
2. Move data aside: `sudo mv /mnt/appdata/langfuse/postgres /mnt/appdata/langfuse/postgres-old`.
3. Create empty folder: `sudo install -d -o 999 -g 999 -m 0700 /mnt/appdata/langfuse/postgres`.
4. Start Postgres (`sudo systemctl start docker-postgres`) and wait 30 seconds.
5. Load dump: `sudo cat /mnt/backup/backups/langfuse/postgres.sql | sudo docker exec -i postgres psql -U postgres` (`role "postgres" already exists` is expected).
6. Start Langfuse (`sudo systemctl start docker-langfuse-web docker-langfuse-worker`), sign in to verify, then delete `postgres-old`.

## Restore from a ZFS snapshot

1. List snapshots: `zfs list -t snapshot -r backup`.
2. Inspect files: `sudo ls /mnt/backup/<dataset>/.zfs/snapshot/<snapshot>/`.
3. Copy needed files out with `sudo cp` and restore their owner.

## Restore PostgreSQL (all databases)

`/mnt/backup/backups/postgresql/all.sql.zstd` dumps Hindsight, Immich, Miniflux, Dawarich, and Horae together for loading whole into an empty PostgreSQL server.
