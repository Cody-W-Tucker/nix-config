---
name: vaultwarden
description: Guide the user through Vaultwarden admin work on the NAS - setting or rotating the admin token, inviting an account, importing a Bitwarden cloud export, or lifting a fail2ban block
---

# Vaultwarden

Vaultwarden runs on the NAS at `https://vault.homehub.tv`, from `modules/services/vaultwarden.nix`. Sign-ups are closed and nothing sends email. The user edits and pushes `nixos-secrets`; agents never do.

## Set or rotate the admin token

The NAS build stops with `the key 'vaultwarden-admin-token' cannot be found` until this key exists.

1. The user runs `nix shell nixpkgs#vaultwarden --command vaultwarden hash` on any host, types a long admin token twice, and saves the token somewhere safe.
2. The user copies the `$argon2id$...` line it prints.
3. In their `nixos-secrets` checkout, the user runs `sops edit secrets/secrets.yaml` and adds `vaultwarden-admin-token: '<the $argon2id$ line>'`, single-quoted.
4. The user commits and pushes `nixos-secrets` and says so.
5. Update the `nixos-secrets` lock (`nix flake update nixos-secrets`) and deliver the change through Kata. The user runs `update`.

## Invite an account

1. The user opens `https://vault.homehub.tv/admin` and enters the admin token.
2. Under _Users_, they invite the email address. No email arrives.
3. They open `https://vault.homehub.tv` and create an account with that address.

## Import from Bitwarden cloud

1. In the Bitwarden web vault, _Tools_ → _Export vault_ as `.json`.
2. In `https://vault.homehub.tv`, _Tools_ → _Import data_ with that file.
3. Delete the export file.
4. The export has no attachments: download them from the cloud vault and attach them again.

## Lift a block

Five failed logins, admin tokens or two-step codes from one address within 10 minutes block that address from the NAS's web apps for 24 hours. Repeat blocks last longer. Addresses on the home LAN are never blocked. Over Tailscale they are. On the NAS, run `sudo fail2ban-client set vaultwarden unbanip <address>`.
