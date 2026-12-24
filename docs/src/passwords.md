# Passwords (Vaultwarden)

Vaultwarden on the NAS at [vault.homehub.tv](https://vault.homehub.tv) serves the official Bitwarden apps and browser extensions at home or over [Tailscale](networking.md).

## Accounts and sync

Sign-ups are closed, so every account starts as an admin invitation. No invitation email arrives; the invited person simply opens [vault.homehub.tv](https://vault.homehub.tv) and creates their account with that address.

In Bitwarden apps, sign in on *self-hosted* with `https://vault.homehub.tv`. Away from home without Tailscale, apps keep showing their cached vault but cannot sync until you reconnect; pull down to sync immediately.

Admin tasks — rotating the admin token, inviting accounts, importing from Bitwarden cloud and lifting blocks — are handled through the `vaultwarden` skill.

## Security and backups

Five failed sign-in or admin attempts from one external address within 10 minutes block that address from NAS web apps for 24 hours (longer on repeats). Home LAN addresses are never blocked; Tailscale addresses are.

The vault database, keys, attachments and Sends are included in nightly Restic backups (see [Backups and recovery](backups.md)).

## How it's built

- [Vaultwarden service and backups](../../modules/web/vaultwarden.nix)
- [Fail2ban blocking policy](../../modules/networking/networking.nix)
- [Vaultwarden admin skill](../../.agents/skills/vaultwarden/SKILL.md)
