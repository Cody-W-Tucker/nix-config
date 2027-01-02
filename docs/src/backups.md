# Backups and sync

Every backup sits in the same box as the originals: Restic and ZFS snapshots are both on the NAS backup pool, so losing the NAS loses both. Restic keeps seven daily, four weekly and six monthly snapshots; ZFS keeps seven daily, four weekly and three monthly.

```mermaid
flowchart LR
    apps["NAS apps"]
    exports["Registered exports<br/>SQLite · PostgreSQL · Langfuse"]
    staged["/mnt/backup/backups"]
    restic["Restic snapshots"]
    zfs["ZFS snapshots"]
    photosDocs["Photos and documents<br/>Immich · Paperless"]
    share["Synced folder<br/>/mnt/backup/Share"]
    personal["Personal vault<br/>/mnt/knowledge/Personal"]
    phone["Your phone"]
    nfsProject["Projects and Knowledge<br/>NFS homes"]
    push["Agent history push<br/>every two hours while beast is awake"]
    beastSessions["beast agent sessions"]
    beastCopy["beast-agents copies"]
    syncAlerts["Sync alerts<br/>notify you, no agent"]
    g2["GAP: no copy leaves the NAS<br/>wanted, no target chosen"]:::gap

    apps -->|"exported before Restic"| exports
    exports -->|"written to"| staged
    staged -->|"backed up by Restic"| restic
    photosDocs -->|"snapshotted to"| zfs
    share -->|"snapshotted to"| zfs
    nfsProject -->|"included directly in nightly Restic"| restic
    beastSessions -->|"snapshotted and rsynced over LAN"| push
    push -->|"writes to"| beastCopy
    beastCopy -->|"copied by Restic"| restic
    share -->|"files waiting an hour, beast unreachable for 30 minutes, or conflict copies"| syncAlerts
    personal <-->|"syncs notes and attachments both ways<br/>excluding .git and .obsidian"| phone
    restic -.- g2
    zfs -.- g2

    classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Nightly Restic | Runs nightly from the NAS, skips when mountpoints are missing, and prunes old snapshots. | [backups.nix](../../modules/system/backups/backups.nix) |
| Exports before Restic | SQLite files are exported consistently, PostgreSQL dumps its cluster, and Langfuse dumps its databases. | [backups.nix](../../modules/system/backups/backups.nix), [backup-options.nix](../../modules/system/backups/backup-options.nix), [Langfuse backups](../../modules/ai/langfuse/backups.nix) |
| ZFS snapshots | Automatic snapshots protect photos, documents, synced files and the backup pool. | [backups.nix](../../modules/system/backups/backups.nix) |
| Backup status | Grafana and [Health](monitoring.md) read the restic exporter; failures, skipped exports and missing metrics alert, and snapshot age is an objective. | [backups.nix](../../modules/system/backups/backups.nix), [_dashboards/](../../modules/system/backups/_dashboards/) |
| NFS shares | The NAS exports Projects and Knowledge read-write to the LAN; beast mounts them live. | [nfs.nix](../../modules/system/nfs.nix) |
| Syncthing | Share syncs Documents, Music, Pictures and Videos between beast and NAS, ignoring build artifacts and `.git`. A second folder syncs `Personal` notes and attachments between the NAS and your phone, ignoring `.git` and `.obsidian`. Three NAS alerts watch Share only, so the phone alone raises none. | [syncthing.nix](../../modules/system/syncthing.nix) |
| Beast session copy | Every two hours while beast is awake, beast snapshots agent databases and sends session folders to the NAS, retrying about every minute for up to an hour after a failed push. | [agent-history.nix](../../modules/ai/coding-agents/agent-history.nix) |

## Nightly Restic

The copy covers your work and every registered app's data.

- **What goes in:** Projects, Knowledge, certificates, PostgreSQL dumps, registered app databases and files, and beast sessions.
- **What comes out:** one encrypted snapshot on the backup pool; the previous PostgreSQL dump beside it.
- **Who uses it:** `backup-recovery` for restores, and `deja` after a successful run.
- **What it relies on:** the backup pool mounted; missing mountpoints skip it.
- **What you can change:** app registrations and retention, including whether to add `/mnt/media`, Music Assistant's library or monitoring history.

## Exports and alerts

Database copies are clean before each snapshot, and a missed copy is loud.

- **What goes in:** SQLite registrations, PostgreSQL for Horae, Hindsight, Miniflux, Immich and Dawarich, and Langfuse's databases.
- **What comes out:** staged exports under `/mnt/backup/backups`; a failed app export keeps the previous good copy and marks the run incomplete.
- **What it relies on:** every registered source existing; one bad export does not stop the snapshot.
- A snapshot over 30 hours old reaches the agent even when a backup job also failed, so both can arrive together.

## ZFS snapshots

Snapshots bring back files that were deleted or damaged in place.

- **What goes in:** Immich photos, Paperless documents, the Share folder and the backup pool.
- **What comes out:** automatic snapshots that can restore older files after a mistake.
- **What it relies on:** the same pool holding live data and the Restic repository.

## NFS shares

Projects and Knowledge stay on the NAS and beast works in them directly.

- **What goes in:** edits on either share.
- **What comes out:** live files on the NAS covered by nightly Restic.
- **Who uses it:** beast's `~/Projects` and `~/Knowledge`, other LAN mounts, and Paperless's consume drop.
- **What it relies on:** the LAN; NFS does not cross Tailscale.

## Syncthing

Documents, Music, Pictures and Videos are one synced folder, snapshotted on the NAS. The `Personal` vault is a second folder, synced between the NAS and your phone without its `.git` or `.obsidian` directories. When Share sync breaks, you hear about it and no agent starts.

- **What goes in:** changes in any of the four home folders on either machine, and `Personal` edits on the NAS or your phone.
- **What comes out:** matching files and ZFS snapshots for Share; build artifacts and `.git` are ignored there. For `Personal`, `.git` and `.obsidian` are ignored, so Git history and desktop configuration stay off the phone. Files waiting an hour, beast unreachable for 30 minutes, or conflict copies alert you only; the phone alone raises none.
- **Who uses it:** you on both machines for Share, and you on your phone for `Personal`; the web folders behind sign-on, and members of the `users` group for Share.
- **What it relies on:** Syncthing on both hosts and your phone; declared devices and folders reset UI edits. The `Personal` folder waits for the Knowledge mount on the NAS before Syncthing starts. A silent beast is never an alert: the waiting and connection readings pause while beast is off or asleep.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| No copy leaves the NAS | Losing the NAS loses originals and backups; no off-site target exists. | Restic can write to a remote repository; pick a target. |
