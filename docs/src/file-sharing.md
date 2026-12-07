# File sharing and sync

On beast, `~/Projects` and `~/Knowledge` are the NAS's directories, and the media folders in `$HOME` sync with the NAS. NFS works on the LAN only, not over Tailscale.

## On beast

| Path | Is |
| --- | --- |
| `~/Projects`, `~/Knowledge` | The NAS's `/mnt/projects` and `/mnt/knowledge` over NFS. The first access after boot pauses briefly while the automount connects. |
| `~/Documents`, `~/Music`, `~/Pictures`, `~/Videos` | Folders in `Share`, synced with the NAS by Syncthing. `.git`, `node_modules`, `.venv`, `__pycache__`, `tmp` and similar folders are not synced, so a repository in `Share` arrives without history. |

## From other devices

Other LAN machines can mount the NAS's NFS exports directly: `/mnt/projects`, `/mnt/knowledge`, and the [Documents](documents.md) consume directory.

## Syncthing

UIs: [beast-syncthing.homehub.tv](https://beast-syncthing.homehub.tv), [nas-syncthing.homehub.tv](https://nas-syncthing.homehub.tv) (Tailscale only). Devices and folders are managed in Nix; anything added in the UI is removed at the next switch.

## Changing it

All in [`modules/file-sharing/`](../../modules/file-sharing):

| To change | Edit |
| --- | --- |
| NFS exports, beast mounts | [`nfs.nix`](../../modules/file-sharing/nfs.nix) |
| Paperless consume-directory export | [`paperless.nix`](../../modules/documents/paperless.nix) |
| Synced folders, ignores, devices | [`syncthing.nix`](../../modules/file-sharing/syncthing.nix) |
