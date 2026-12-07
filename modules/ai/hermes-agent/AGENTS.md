# Hermes on the NAS

`den.aspects.hermes-agent` is one aspect spread over this directory, like
`graphical/`. Each file owns one concern:

- `hermes-agent.nix`: the pinned upstream module, package, unit, secrets,
  firewall and backups.
- `settings.nix`: models, toolsets per platform, channels and voice.
- `plugins.nix`: every Hermes plugin and the Python packages it needs.
- `egress.nix`: the `hermes` user's nftables fallback and the unit's path
  boundaries.
- `context.nix`: the SOUL and documents, the `codyos.hermes-agent.services`
  option behind the SOUL's service map, MCP servers, and the bridge that runs
  QMD and deja as Cody. Neither mounts his home into Hermes.
- `reading.nix`: Miniflux access, the loopback-only Calibre importer
  (`/epub`, `/reading`), the Reading-shelf helper that holds the Calibre-Web
  login, and the `reading` starter skill that teaches Hermes to use them.

Tool procedures belong in a starter skill next to the tool, not in the SOUL.
The SOUL carries role and identity, which every turn needs.

Do not reintroduce a Home Manager gateway or dashboard.

- The gateway (`hermes-agent`) is the only Hermes process. It serves the Webapp
  on 9119 for Desktop and browsers. Do not bring back `backend.mode` or a
  `hermes dashboard` unit: each is a second copy of Hermes that runs its own
  chats and needs every unit-level fix applied twice.
- `services.hermes-agent.stateDir` belongs to the `hermes` system user.
  Upstream installs `config.yaml` and `.env` into `${stateDir}/.hermes` at
  activation; put lasting settings in Nix, not in that file at runtime.
- `context.nix` compiles the living SOUL before startup; do not also install
  `SOUL.md` via `hermesHomeFiles`.
- Hermes owns installed skills and their enable/disable state. Tool features
  can publish starter files under `/etc/hermes/starter-skills` for manual import;
  do not seed or reconcile the active skill library on activation.
- `platform_toolsets` limits what each platform sees, not what the OS permits.
- Hermes is a trusted personal assistant with the whole homelab. The threat
  is someone else steering it, so guard who can command it, what a hijacked
  turn can reach that grants more power than Hermes has, and recovery. Its
  terminal runs on the host backend inside the gateway's systemd unit; do not
  add a per-tool sandbox or per-service allowlists. The fallbacks are the
  unit (`ProtectSystem=strict`; `InaccessiblePaths` over the backup
  repository, app databases and system sockets), the egress policy that
  rejects only SSH and the Starlink management planes, and the root-run
  Google token refresh that keeps the refresh token out of Hermes. Hermes's
  smart approvals cover the rest.
- Hermes acts on GitHub (issues, triage) through `gh` with the root-owned
  `hosts.yml` under `GH_CONFIG_DIR`. Do not move the token into `.env` as
  `GH_TOKEN`/`GITHUB_TOKEN`: Hermes scrubs those from child processes and
  `env_passthrough` cannot re-allow them.
- Give Hermes a new service by declaring `codyos.hermes-agent.services.<name>`
  next to the code that wires it; the SOUL lists it on the next restart.
  Upstream replaces rather than merges lists in `settings`.
- Do not set what upstream or Hermes already defaults, except
  `workingDirectory`, which upstream requires when `documents` is set.
  `plugins.enabled` is an allowlist: an installed plugin missing from it is
  dead weight. Removing a key from `settings` does not remove it from the live
  `config.yaml`; set the key to the value you want instead.

Check Den routing and merged settings before debugging the live service.
Gateway and Webapp diagnostics use system `journalctl`, not `--user`.
