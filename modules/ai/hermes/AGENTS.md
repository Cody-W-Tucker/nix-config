# Hermes on the NAS

`hermes.nix` owns what every gateway shares: the pinned module and package, settings, API and browser environment, Hindsight, nginx and backups. `hermes-egress.nix` owns the egress policy and `hermes-desktop.nix` the app on beast. `hermes-cody.nix` and `hermes-jordan.nix` hold only what differs for that person; when both need a thing, add it to `hermes.nix` once. Cody's gateway is upstream's `services.hermes-agent`, described to the shared code by `codyos.hermes.main`; do not move it to `codyos.hermes.instances`, because every feature module contributes to `services.hermes-agent`. Feature-specific integrations (MCP servers, plugins, skills, helpers, secrets, env lines and loopback ports) contribute to `den.aspects.hermes-cody` from their owning feature modules (`actual-budget.nix`, `calibre.nix`, `karakeep.nix`, `mealie.nix`, `paperless.nix`, `deja.nix`, `qmd.nix`, `hindsight.nix`, `home-assistant.nix`, `langfuse.nix`).

- Keep procedures and environment facts in skills. Reserve SOUL for personality, role and identity.
- `deja.nix` and `qmd.nix` bridge deja and QMD as Cody without mounting his home into Hermes.
- `calibre.nix` owns Miniflux feed access; the `reading` skill calls the Calibre server and the Reading-shelf helper directly. Keep the Calibre-Web login in the Reading-shelf helper.
- `actual-budget.nix` runs `actual` via `npx` at the loopback server's version. Keep its password and sync ID in `hermes-budget-env`.
- Hermes installs and owns specialist profiles from `prompts/bots/<name>/`, including SOUL and skills. Profiles share the `hermes` user and cannot isolate people or secrets. Use Nix for a separate system user when a bot runs unattended, has terminal, file or browser access, or belongs to another person. `modules/ai/hermes/hermes-jordan.nix` is that case: a second gateway under its own user that reuses this package and the upstream `moduleCommon.nix` helpers and keeps its own SOPS env and Hindsight bank.

- The gateway (`hermes-agent`) is the only Hermes process for Cody. It serves the Webapp
  on 9119 for Desktop and browsers. Do not bring back a Home Manager gateway, `backend.mode` or a
  `hermes dashboard` unit: each is a second copy of Hermes that runs its own
  chats and needs every unit-level fix applied twice.
- `services.hermes-agent.stateDir` belongs to the `hermes` system user.
  Upstream installs `config.yaml` and `.env` into `${stateDir}/.hermes` at
  activation, replacing only the keys Nix declares.
- Hermes owns its `config.yaml`. Declare a key in `settings` only when it points at
  something this repository provides (a port, path, plugin, peer or local service) or is a
  safety or privacy choice to restore on every switch. Leave models, delegation, toolsets,
  tool search, display, voice, compression and limits to Hermes: a declared key undoes the
  person's own change at the next switch. Settings for both people go in `defaultSettings`
  in `hermes.nix`.
- `hermes-cody.nix` builds the SOUL from the `prompts` input's
  `soul` between a Hermes prefix and suffix, and links it
  into `${hermesHome}/SOUL.md` before startup; do not also install `SOUL.md`
  via `hermesHomeFiles`. It also ships that input's persona skills as the
  `cognitive-assistant` pack.
- A tool's Hermes skill ships beside the tool as `/etc/hermes/skills/<pack>`;
  every such pack is a read-only `skills.external_dirs` entry. Hermes owns
  `~/.hermes/skills`, what it learns or installs there, and every skill's
  enable/disable state: do not copy skills into that library or set
  `skills.disabled` from Nix.
- `extraPythonPackages` join Hermes's venv, which rejects a package its lock already
  ships. Keep `dependencies` to what the lock lacks (only `backoff` for Langfuse) with
  `dontCheckRuntimeDeps`; do not restore nixpkgs' full dependency list.
- `platform_toolsets` limits what each platform sees, not what the OS permits.
- Hermes is a trusted personal assistant. Its terminal runs on the host
  backend inside the gateway's systemd unit; do not add a per-tool sandbox.
  The boundaries are its own system user, file permissions, the egress policy, and
  the root-run Google token refresh that keeps the refresh token out of Hermes.
  Do not add `InaccessiblePaths`: cron needs Hermes's user service manager, and
  `systemd-run --user` starts processes outside the unit. Close a path to Hermes
  with its file permissions instead.
- Hermes acts on GitHub (issues, triage) through `gh` with the root-owned
  `hosts.yml` under `GH_CONFIG_DIR`. Do not move the token into `.env` as
  `GH_TOKEN`/`GITHUB_TOKEN`: Hermes scrubs those from child processes and
  `env_passthrough` cannot re-allow them.
- Give Hermes an npm or Python tool through a version-pinned `npx`/`uvx`
  wrapper in `extraPackages`, not a package under `packages/`. Package it only
  when Cody asks for that.
- Do not describe a service Hermes already sees as a tool, plugin or skill. Add a line to the
  `homelab` skill in `hermes-cody.nix` only for one it reaches by URL or that needs a cue for when to use it.
  Upstream replaces rather than merges lists in `settings`.
- Do not set what upstream or Hermes already defaults, except
  `workingDirectory`, which pins media delivery, backups, and the workspace path taught to skills.
  `plugins.enabled` is an allowlist: an installed plugin missing from it is
  dead weight. Removing a key from `settings` does not remove it from the live
  `config.yaml`.

Check Den routing and merged settings before debugging the live service.
Gateway and Webapp diagnostics use system `journalctl`, not `--user`.
