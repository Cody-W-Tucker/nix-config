# Passwords (Vaultwarden)

Vaultwarden on the NAS, at [vault.homehub.tv](https://vault.homehub.tv), is a password server for the official Bitwarden apps and browser extensions. It is reachable at home or over Tailscale.

Sign-ups stay closed, so every account starts as an invitation. You invite an address from the admin console, and no email ever arrives. The invited address then creates its account directly at [vault.homehub.tv](https://vault.homehub.tv).

The NAS build stops with `the key 'vaultwarden-admin-token' cannot be found` until that secret exists. The vault stays unavailable until the key is pushed and the lock is updated. Admin work belongs to an agent with the vaultwarden skill, including the token, invitations, imports, and blocks.

On the Bitwarden login screen the app offers _self-hosted_ as the place to log in. You enter `https://vault.homehub.tv` as the server URL and sign in there. Away from home without Tailscale the apps cannot sync, and they still show the vault from their last sync. Changes from another device reach a phone at its next sync rather than at once. A pull down in the vault list syncs now.

An import from the Bitwarden cloud leaves attachments behind, since the export file holds no attachments. You download them from the cloud vault and attach them again. The export file holds every password in plain text, so you delete it after the import lands.

Wrong guesses carry a visible cost. Five failed logins, admin tokens, or two-step codes from one address within 10 minutes block that address from the NAS web apps for 24 hours. Repeat blocks last longer. Addresses on the home LAN never face a block, while addresses over Tailscale do.

The vault database, keys, attachments, and Sends sit in the nightly Restic backup. To restore the database, follow [Bring back an app database](backups.md#bring-back-an-app-database) with the app name `vaultwarden` and the owner `vaultwarden:vaultwarden`.

## Changing it

| To change | Edit |
| --- | --- |
| Address, sign-ups, upload size, blocking, backup paths | [`vaultwarden.nix`](../../modules/web/vaultwarden.nix) |
| How many failures block, and for how long | [`networking.nix`](../../modules/networking/networking.nix) |
