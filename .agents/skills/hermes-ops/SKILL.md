---
name: hermes-ops
description: Guide the user through Hermes operator tasks on the NAS — checking service logs, cleaning removed Nix keys from live config, restarting after secret rotation, and enrolling or debugging Google Workspace OAuth tokens.
---

# Hermes operations

Hermes runs on the NAS as `hermes-agent` (Jordan's separate instance runs as `hermes-jordan`).

## Configuration changes and service checks

- Hermes owns its `config.yaml`: change models, toolsets, display and similar settings by asking Hermes to edit that file, or in chat (`/model <name> --global`). The app's settings page and `hermes config set` refuse, because Nix manages the install.
- Nix declares only machine wiring and safety settings, in `modules/ai/hermes/hermes.nix` (both people), `hermes-cody.nix` and `hermes-jordan.nix`. Activation restores those keys and preserves the rest (including `/skills` toggles).
- Removing a key from Nix does **not** delete it from live configuration; remove obsolete keys from the live config manually after switching.
- Check service health and logs on the NAS with `systemctl status hermes-agent` and `journalctl -u hermes-agent`.
- After rotating a Hermes secret and applying the config, restart if needed: `sudo systemctl restart hermes-agent`.

## Enroll Google Workspace OAuth

The user edits and pushes `nixos-secrets`; agents never handle raw OAuth credentials.

1. Run a `gws` login carrying only the scopes Hermes should have (do not reuse a full personal login).
2. In `nixos-secrets`, run `sops edit secrets/hermes-gws.yaml` and place the JSON output of `gws auth export --unmasked` as a YAML block string under `oauth: |-` indented by two spaces (keep the export out of terminal logs and chat).
3. Commit and push `nixos-secrets`, then update the `nixos-secrets` flake lock in CodyOS and deploy to the NAS.

## Troubleshoot Google Workspace tokens

- If `gws` reports no access token, check `systemctl status hermes-gws-token.timer` (a missing unit means enrollment is incomplete).
- Check refresh errors with `journalctl -u hermes-gws-token`.
- Verify live Gmail access without sending anything by asking Hermes to run `gws gmail users labels list --params '{"userId":"me"}'` in its terminal.
