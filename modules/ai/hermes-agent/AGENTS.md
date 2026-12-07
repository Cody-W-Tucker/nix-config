# Hermes on the NAS

`den.aspects.hermes-agent` is one aspect spread over this directory, like
`graphical/`. Each file owns one concern:

- `hermes-agent.nix`: the pinned upstream module, package, unit, secrets,
  firewall and backups.
- `settings.nix`: models, toolsets per platform, channels and voice.
- `plugins.nix`: every Hermes plugin and the Python packages it needs.
- `sandbox.nix`: the `codyos.hermes-agent.{egress,sandbox}` options, the
  bubblewrap terminal and the `hermes` user's nftables egress policy.
- `context.nix`: the SOUL and documents, MCP servers, and the bridge that runs
  QMD and deja as Cody. Neither mounts his home into Hermes.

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
- Add terminal mounts through `codyos.hermes-agent.sandbox.binds` and loopback
  ports through `codyos.hermes-agent.egress.loopbackPorts`; upstream replaces
  rather than merges lists in `settings`. Check the system units as well as the
  terminal when changing a trust boundary: MCP, gateway tools and cron are not
  all terminal commands.

Check Den routing and merged settings before debugging the live service.
Gateway and Webapp diagnostics use system `journalctl`, not `--user`.
