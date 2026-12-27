# Backups and recovery

The NAS runs nightly Restic backups and automatic ZFS snapshots onto its local backup pool. These copies protect against accidental deletion or corruption, not losing the NAS itself — they are not off-site.

## What is backed up

| Data | How it is kept |
| --- | --- |
| Projects, Knowledge, Hermes, Karakeep assets, Langfuse objects, Vaultwarden keys/attachments, agent sessions and interview ledgers | Nightly Restic at 05:00 (7 daily, 4 weekly, 6 monthly snapshots) |
| App SQLite databases and Langfuse (ClickHouse and Postgres) | Nightly clean exports before the 05:00 Restic run |
| PostgreSQL databases (Hindsight, Immich, Miniflux, Dawarich, Horae) | Nightly full dump for clean restore into an empty server |
| Photos, documents and synced files | Automatic ZFS snapshots (7 daily, 4 weekly, 3 monthly) |
| Media library (`/mnt/media`) | Not backed up |

If the backup pool is unmounted, the 05:00 job skips cleanly and the [backup panels](monitoring.md) stay empty until it is mounted again. If one app SQLite database is missing or cannot be copied, its export is skipped and the previous good export stays in the snapshot. The rest of the backup still runs, and you get one Inbox message saying the snapshot was saved but something was left out. If a nightly backup itself fails, is overdue, or stops reporting, an agent starts on it and you get one Inbox message with a link to follow along; see [System health and unresolved failures](monitoring.md#system-health-and-unresolved-failures).

## Recovering data or a host

Step-by-step restore commands live in skills so an agent can guide you safely during an incident:

- Use the **`backup-recovery`** skill to restore files from Restic, roll back an app database, restore Hermes or Langfuse, or copy files from a ZFS snapshot.
- Use the **`new-machine`** skill to provision and join a replacement or additional NixOS host.

## How it's built

- [Restic and ZFS backup schedule](../../modules/backups/backups.nix)
- [Agent escalation for a failed backup](../../modules/observability/escalate.nix)
- [Backup conventions for aspects](../../modules/backups/AGENTS.md)
- [Backup recovery skill](../../.agents/skills/backup-recovery/SKILL.md)
- [New machine skill](../../.agents/skills/new-machine/SKILL.md)
