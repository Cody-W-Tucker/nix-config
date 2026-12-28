# CodyOS manual

Write for a capable NixOS user living on CodyOS. Use "beast" and "the NAS" in prose, `beast` and `nas` in code.
Name a host only where the experience differs. A scan from beast to Paperless on the NAS is an example of a flow worth diagramming.

## Page ownership

- `index.md`: Why CodyOS exists, the feedback loop (`Why / What / How it is experienced`) and how the loop works.
- `getting-started.md`: Deploy and maintenance commands, what runs without you, updating secrets and adding a machine.
- `desktop.md`: Hyprland login, theming, shortcuts, Waybar, notifications and idle/lock behavior.
- `apps.md`: Everyday desktop apps, Neovim, terminal extras, Obsidian and beast desk hardware.
- `speech.md`: Local dictation, meetings and Annotate (linking Hex docs), voice with Hermes and NAS speech endpoints.
- `harness.md`: Coding agent harnesses, shared MCP tools, session recall, shared skills, Browse, Inbox and Langfuse tracing.
- `hermes.md`: Cody's and Jordan's Hermes instances, Hindsight memory banks, capabilities and skills.
- `context-sources.md`: Karakeep bookmarks, Hister browsing history, Miniflux feeds and Obsidian notes — and how agents search them during research.
- `web-apps.md`: Home dashboard, everyday NAS web apps, dev-port previews and single sign-on (`auth.homehub.tv`).
- `media.md`: Movies, TV, music, books, audiobooks and CastSponsorSkip.
- `documents.md`: Scanning and dropping documents into Paperless, Paperless MCP via Hermes and Paperless-GPT.
- `passwords.md`: Vaultwarden password sync, invitations and fail2ban behavior.
- `file-sharing.md`: NFS mounts and Syncthing sync across machines.
- `networking.md`: Home LAN, Tailscale, DNS ad-blocking, fail2ban, media VPN kill-switch and NAS binary cache.
- `monitoring.md`: Grafana, Uptime Kuma (customer websites), Langfuse, `runtime-truth` health guards and outbound egress audit.
- `backups.md`: What is backed up, retention and where recovery procedures live (in skills).

Keep procedures, disaster recovery and operator commands in `.agents/skills/` (`backup-recovery`, `new-machine`, `hermes-ops`, `vaultwarden`). Keep Den layout and flake-check internals in `modules/AGENTS.md` and `AGENTS.md`. `deja` holds decision history.

## Maps

`docs/maps.nix` holds the diagrams on `harness.md` and `hermes.md`. `nix run .#docs-maps` draws them with [gen-inspect](https://github.com/sini/gen-inspect) into `docs/src/maps/`, and each page includes its file inside a `mermaid` block.

- `standsFor` gives the plain name a person would use for each configured MCP server or Hermes service. Join an existing name before adding a box.
- List a Hermes service under `unseen` only when no one asks for it by name.
- Only `standsFor` is compared with the configuration. Verify Jordan's reach, the ways in and what comes back against `modules/` yourself.
- Keep a map to about 15 boxes. When two agents reach the same things, route both through one shared box.
- Each kind of box has a section on the page that says what the person can do with it.

## CodyOS checks and publishing

`nix build .#checks.x86_64-linux.docs` runs `playbook-docs check` as part of `nix flake check`.
[The docs workflow](../.github/workflows/docs.yml) publishes to GitHub Pages on pushes to `main`.
