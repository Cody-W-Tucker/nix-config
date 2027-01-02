# Self-hosted services

Each file is one self-hosted service. `../system/nginx.nix` provides `mkNginxVhost` on every host and the NAS ingress (`den.aspects.nginx.server`).

- Add a service as `modules/services/<name>.nix` with `den.aspects.<name>.nixos` and `den.aspects.<purpose>.includes = [ den.aspects.<name> ];` in the same file.
- Name the vhost `"<name>.${domain}"` with `inherit (config.codyos.site) domain;` and build it with `mkNginxVhost`. Read every address, user and path from `config.codyos.site`.
- Register the service's data with the [NAS backup contract](../system/backups/AGENTS.md).
- Put cross-host proxy routes in the ingress. Register a Homepage card in the aspect that owns its URL; cards appear only on the host that includes them.
- Custom options go under `codyos.*` or `nas.*`, unless you are deliberately extending an upstream module.
- Import an upstream NixOS module only in the one aspect that uses it (`vpn-confinement` in `media-library`).

## Context sources and automations

`miniflux.nix` is the reader and holds the `miniflux-curator` aspect; `karakeep.nix` is the bookmark service and holds the `karakeep-triage` aspect. Reusable scheduled jobs live here too.

- Make each reusable automation one `den.aspects.<name>`, registered upward in `den.aspects.reading.includes` from the same file. Put long scripts in a nearby `_` path.
- A one-host job goes in its owning aspect, not a new reusable module.
- Use `systemd.services` with `systemd.timers` or `startAt`, and `Persistent = true` where missed runs must catch up. Put every command the script calls in its `runtimeInputs` or the unit's `path`.
- When changing an endpoint, evaluate the setting on the producer and on each consumer and confirm they agree. Claim connectivity only after checking from the consumer.
