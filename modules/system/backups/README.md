# Backups

Central Restic backup configuration, SQLite dump coordination, ZFS snapshot monitoring, and backup dashboards on `nas`. See [AGENTS.md](AGENTS.md) for backup registration rules and [the Backups and sync book page](../../../docs/src/backups.md).

## Files here

| Path | Purpose |
| --- | --- |
| [backups.nix](backups.nix) | Shared `backups` aspect, `nas-files` Restic job, Restic exporter, and freshness/failure alerts |
| [backup-options.nix](backup-options.nix) | `nas.backups.{units,sqlite,sqliteMatching}` options and pre-backup SQLite dump unit |
| [_dashboards/](_dashboards/) | Grafana backup status dashboard (`nas-backups.json`) |
