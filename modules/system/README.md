# System

Core NixOS plumbing, networking, auth, secrets, backups, monitoring, Nix updates, and file sync.

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/nixos-secrets](https://github.com/Cody-W-Tucker/nixos-secrets) | Private SOPS-encrypted secrets flake | [secrets.nix](secrets.nix) |
| [Mic92/sops-nix](https://github.com/Mic92/sops-nix) | Runtime SOPS secret decryption and templates | [secrets.nix](secrets.nix) |
| [StevenBlack/hosts](https://github.com/StevenBlack/hosts) | Ad and malware blocklist for NAS Unbound DNS | [dns.nix](dns.nix) |

## Directories and modules

| Path | Purpose | Book |
| --- | --- | --- |
| [backups/](backups/README.md) | NAS Restic backups, SQLite dump options, and Grafana dashboard | [backups.md](../../docs/src/backups.md) |
| [monitoring/](monitoring/README.md) | Prometheus, Loki, Grafana, egress audit, runtime truth, and Kintsugi escalation | [monitoring.md](../../docs/src/monitoring.md) |
| [nix/](nix/README.md) | Nix daemon, Harmonia binary cache, nightly builds/inputs/repair, needs, workarounds | [system-updates.md](../../docs/src/system-updates.md) |
| [syncthing.nix](syncthing.nix), [syncthing/](syncthing/) | Syncthing sync between `nas`, `beast`, and phone plus probe scripts | [backups.md](../../docs/src/backups.md) |
| [authelia.nix](authelia.nix), [nginx.nix](nginx.nix) | Single sign-on (`auth.*`), `mkNginxVhost` helper, and TLS reverse proxy on `nas` | [network.md](../../docs/src/network.md) |
| [networking.nix](networking.nix), [dns.nix](dns.nix) | Tailscale, hardened SSH, fail2ban, and NAS Unbound DNS resolver | [network.md](../../docs/src/network.md) |
| [nfs.nix](nfs.nix) | `/mnt/projects` and `/mnt/knowledge` exports on `nas` and mounts on `beast` | [backups.md](../../docs/src/backups.md) |
| [nvidia.nix](nvidia.nix) | NVIDIA driver, CUDA/Vulkan graphics, GPU exporter, and NAS power limits | [local-models.md](../../docs/src/local-models.md) |
| [site.nix](site.nix), [secrets.nix](secrets.nix) | `codyos.site` shared facts (`domain`, LAN, hosts, user) and SOPS wiring | — |
| [hardware-baseline.nix](hardware-baseline.nix), [defaults.nix](defaults.nix), [docker.nix](docker.nix) | Shared systemd-boot/swap/fwupd baseline, global OS defaults, and Docker engine | — |
