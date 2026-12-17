# Hermes on the NAS

`den.aspects.hermes-agent` is one aspect spread over this directory, like
`graphical/`. Each file owns one concern:

- `hermes-agent.nix`: the pinned upstream module, package, unit, secrets,
  firewall and backups.
- `settings.nix`: models, toolsets per platform, channels and voice.
- `plugins.nix`: every Hermes plugin and the Python packages it needs.
- `egress.nix`: the `hermes` user's nftables egress policy and hidden paths.
- `homelab.nix`: the `codyos.hermes-agent.services` option and the `homelab`
  skill built from it.
- `context.nix`: the SOUL, MCP servers, and the bridge that runs
  QMD and deja as Cody. Neither mounts his home into Hermes.
- `bots.nix`: specialist profiles under `codyos.hermes-agent.bots.<name>`, served
  by the same gateway. `_bot-config.py` fails the build when a bot resolves to a
  tool its `tools` list does not name. `_seed-bot.sh` seeds writable SOUL and
  skills copies into each profile, keeping the last installed seed of each item
  under `<profile>/.seeds` as the baseline.
- `reading.nix`: Miniflux access, the loopback-only Calibre importer
  (`/epub`, `/reading`), the Reading-shelf helper that holds the Calibre-Web
  login, and the `reading` skill that teaches Hermes to use them.
- `budget.nix`: the `actual` CLI against Actual on loopback, its password and
  sync ID in `hermes-budget-env`, and the `budget` skill. The CLI runs through `npx`
  at the server's version.

Tool procedures and environment facts belong in a skill (the `homelab`
skill for where things are), not in the SOUL. The SOUL carries only
personality, role and identity.

A bot's SOUL and skills seed from the `prompts` repository under `bots/<name>/`.
`bots.nix` installs writable copies as the bot's own `SOUL.md` and
`skills/<slug>/`; the bot may change them, and `<profile>/.seeds` holds the last
installed seed of each item so later seed improvements reach only copies the bot
has not changed. Nix owns the bot's whole `config.yaml` and its limits, because
the SOUL and skills are the bot's to change. Hermes owns the bot's memory and
sessions. Keep names and target lists out of both public repositories: they
belong in the bot's memory.

- A profile is not a sandbox: every bot runs as the `hermes` user. What a bot
  cannot do rests on the tools it lacks. Before giving one a terminal, files,
  a browser or a schedule, move it to its own system user.
- Give a bot only the credentials it needs in `hermes-bot-env`, never the
  `hermes` secret: it holds the main agent's platform tokens.
- Plugin toolsets are on by default even beside an explicit list, so a toolset
  that upstream or a new plugin adds must join `withheld`.

Do not reintroduce a Home Manager gateway or dashboard.

- The gateway (`hermes-agent`) is the only Hermes process. It serves the Webapp
  on 9119 for Desktop and browsers. Do not bring back `backend.mode` or a
  `hermes dashboard` unit: each is a second copy of Hermes that runs its own
  chats and needs every unit-level fix applied twice.
- `services.hermes-agent.stateDir` belongs to the `hermes` system user.
  Upstream installs `config.yaml` and `.env` into `${stateDir}/.hermes` at
  activation; put lasting settings in Nix, not in that file at runtime.
- `context.nix` builds the SOUL from the `prompts` input's
  `soul` between a Hermes prefix and suffix, and links it
  into `${hermesHome}/SOUL.md` before startup; do not also install `SOUL.md`
  via `hermesHomeFiles`. It also ships that input's persona skills as the
  `cognitive-assistant` pack.
- A tool's Hermes skill ships beside the tool as `/etc/hermes/skills/<pack>`;
  every such pack is a read-only `skills.external_dirs` entry. Hermes owns
  `~/.hermes/skills`, what it learns or installs there, and every skill's
  enable/disable state: do not copy skills into that library or set
  `skills.disabled` from Nix.
- `platform_toolsets` limits what each platform sees, not what the OS permits.
- Hermes is a trusted personal assistant. Its terminal runs on the host
  backend inside the gateway's systemd unit; do not add a per-tool sandbox.
  The boundaries are the ones every Hermes process shares: the unit
  (`ProtectSystem=strict`, `InaccessiblePaths`), the egress policy, and the
  root-run Google token refresh that keeps the refresh token out of Hermes.
  Hermes's own approvals and file safety cover the rest.
- Hermes acts on GitHub (issues, triage) through `gh` with the root-owned
  `hosts.yml` under `GH_CONFIG_DIR`. Do not move the token into `.env` as
  `GH_TOKEN`/`GITHUB_TOKEN`: Hermes scrubs those from child processes and
  `env_passthrough` cannot re-allow them.
- Give Hermes an npm or Python tool through a version-pinned `npx`/`uvx`
  wrapper in `extraPackages`, not a package under `packages/`. Package it only
  when Cody asks for that.
- Declare each service Hermes uses as `codyos.hermes-agent.services.<name>`
  beside its wiring; upstream replaces rather than merges lists in `settings`.
- Do not set what upstream or Hermes already defaults, except
  `workingDirectory`, which pins media delivery, backups, and the workspace path taught to skills.
  `plugins.enabled` is an allowlist: an installed plugin missing from it is
  dead weight. Removing a key from `settings` does not remove it from the live
  `config.yaml`; set the key to the value you want instead.

Check Den routing and merged settings before debugging the live service.
Gateway and Webapp diagnostics use system `journalctl`, not `--user`.
