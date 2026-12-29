# Hermes on the NAS

Read `cody/hermes-cody.nix` or `jordan/hermes-jordan.nix` first: each says what that person's Hermes gets. What both share is written once in `_gateway.nix`, and `_package.nix` builds the package.

- Upstream's module runs one gateway, so Cody's is `services.hermes-agent` and Jordan's is `services.hermes-jordan`, declared in `jordan/second-gateway.nix` from upstream's own helpers. Its activation script and systemd unit do for Jordan what upstream's module does for Cody. Do not move Cody's there: every feature module contributes to `services.hermes-agent`.
- A feature that connects a service to Hermes (an MCP server, plugin, skill, helper or secret) adds itself to `den.aspects.hermes-cody` from its own file, such as `mealie.nix` or `deja.nix`.
- A plugin in `extraPlugins` is enabled by its derivation name, so name the derivation after the plugin.
- Keep procedures and environment facts in skills. Reserve SOUL for personality, role and identity.
- `deja.nix` and `qmd.nix` bridge deja and QMD as Cody without mounting his home into Hermes.
- `miniflux.nix` owns feed access and the `reading` skill.
- `actual-budget.nix` runs `actual` via `npx` at the loopback server's version. Keep its password and sync ID in `hermes-budget-env`.
- Hermes installs and owns specialist profiles from `prompts/bots/<name>/`, including SOUL and skills. Profiles share the `hermes` user and cannot isolate people or secrets. Use Nix for a separate system user when a bot runs unattended, has terminal, file or browser access, or belongs to another person. Jordan's Hermes is that case.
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
  person's own change at the next switch. Settings for both people go in
  `_gateway.nix`.
- `cody/persona.nix` builds the SOUL from the `prompts` input's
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
  The boundaries are its own system user, file permissions and the root-run Google token refresh that keeps the refresh token out of Hermes.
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
- The `homelab` skill lists services from their Homepage cards. Describe a service on its card, not in the skill.
- Back up only what Hermes cannot rebuild. Its tools, runtime, caches, logs and checkpoints stay out of Restic.
- `TimeoutStopSec` matches what Hermes needs to let running scheduled jobs finish (`gateway/restart.py`); do not lower it.
- Upstream replaces rather than merges lists in `settings`.
- Do not set what upstream or Hermes already defaults, except
  `workingDirectory`, which pins media delivery, backups, and the workspace path taught to skills.
  Removing a key from `settings` does not remove it from the live
  `config.yaml`.

Check Den routing and merged settings before debugging the live service.
Gateway and Webapp diagnostics use system `journalctl`, not `--user`.
