# File sharing and sync

On beast, `~/Projects` and `~/Knowledge` mount directly from the NAS over NFS, while your media folders stay synced through Syncthing. NFS works on the home LAN only, not over Tailscale.

## On beast

| Path | Behavior |
| --- | --- |
| `~/Projects`, `~/Knowledge` | Automounted from the NAS over NFS. The first access after boot pauses briefly while the mount connects. |
| `~/Documents`, `~/Music`, `~/Pictures`, `~/Videos` | Synced with the NAS by Syncthing. Build artifacts and `.git` directories are excluded, so repositories in synced folders arrive without history. |

Other LAN machines can also mount the NAS's projects, knowledge and [Paperless consume](documents.md) NFS shares directly.

## Syncthing

Open the Syncthing interfaces over Tailscale at [beast-syncthing.homehub.tv](https://beast-syncthing.homehub.tv) and [nas-syncthing.homehub.tv](https://nas-syncthing.homehub.tv). Devices and folders are declared in Nix, so edits made in the web UI reset on the next switch.

## How it's built

- [NFS server and beast mounts](../../modules/file-sharing/nfs.nix)
- [Syncthing folders and ignores](../../modules/file-sharing/syncthing.nix)
- [Paperless consume share](../../modules/documents/paperless.nix)
