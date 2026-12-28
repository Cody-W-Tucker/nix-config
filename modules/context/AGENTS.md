# Context sources and automations

`miniflux.nix` is the reader and holds the `miniflux-curator` aspect; `karakeep.nix` is the bookmark service and holds the `karakeep-triage` aspect. Reusable scheduled jobs live here too.

- Make each reusable automation one `den.aspects.<name>`, registered upward in `den.aspects.context.includes` from the same file. Put long scripts in a nearby `_` path.
- A one-host job goes in its owning aspect, not a new reusable module.
- Use `systemd.services` with `systemd.timers` or `startAt`, and `Persistent = true` where missed runs must catch up. Put every command the script calls in its `runtimeInputs` or the unit's `path`.
- When changing an endpoint, evaluate the setting on the producer and on each consumer and confirm they agree. Claim connectivity only after checking from the consumer.
