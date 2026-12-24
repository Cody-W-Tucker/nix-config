# CodyOS manual

Write for a capable NixOS user living on CodyOS. Use "beast" and "the NAS" in prose, `beast` and `nas` in code.
Name a host only where the experience differs. A scan from beast to Paperless on the NAS is an example of a flow worth diagramming.

## Page ownership

- `index.md`: Why CodyOS exists, the feedback loop (`Why / What / How it is experienced`) and core principles.
- `getting-started.md`: Working on CodyOS day to day, the deploy commands you type, what runs without you, updating secrets and dev-port previews.
- `desktop.md`: Hyprland login, theming, shortcuts, Waybar, notifications and idle/lock behavior.
- `apps.md`: Everyday desktop apps, Neovim, terminal extras, Obsidian and beast desk hardware.
- `speech.md`: Local dictation, screen annotation, meeting recording, voice with Hermes and NAS speech endpoints.
- `harness.md`: Coding agent harnesses, shared MCP tools, session recall, shared skills, Ratchet guardrails, Browse, Inbox and Langfuse tracing.
- `hermes.md`: Cody's and Jordan's Hermes assistants, peer messaging, Hindsight memory banks, capabilities, Meet notes and skills.
- `web-apps.md`: Home dashboard, everyday NAS web apps and single sign-on (`auth.homehub.tv`).
- `media.md`: Movies, TV, music, books, audiobooks and CastSponsorSkip.
- `documents.md`: Scanning and dropping documents into Paperless and Paperless-GPT.
- `feeds-and-bookmarks.md`: Miniflux, Karakeep, feed curation and bookmark sorting.
- `browsing-history.md`: Hister browsing history across browser and agents.
- `passwords.md`: Vaultwarden password sync, invitations and fail2ban behavior.
- `file-sharing.md`: NFS mounts and Syncthing sync across machines.
- `networking.md`: Home LAN, Tailscale, DNS ad-blocking, fail2ban, media VPN kill-switch and NAS binary cache.
- `monitoring.md`: Grafana, Uptime Kuma, Langfuse, unresolved failures, logs and outbound egress audit.
- `backups.md`: What is backed up, retention and where recovery procedures live (in skills).

Keep procedures, disaster recovery and operator commands in `.agents/skills/` (`backup-recovery`, `new-machine`, `hermes-ops`, `vaultwarden`). Keep Den layout and flake-check internals in `modules/AGENTS.md` and `AGENTS.md`. `deja` holds decision history.

## CodyOS checks and publishing

`nix build .#checks.x86_64-linux.docs` runs `playbook-docs check` as part of `nix flake check`.
[The docs workflow](../.github/workflows/docs.yml) publishes to GitHub Pages on pushes to `main`.
