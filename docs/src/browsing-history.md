# Browsing history (Hister)

Hister on the NAS records every page you visit so you and your coding agents can search it later at [hister.homehub.tv](https://hister.homehub.tv).

## Search your history

Open [hister.homehub.tv](https://hister.homehub.tv) and sign in with Hister's own account (separate from [single sign-on](web-apps.md#signing-in-single-sign-on)).

Install the Hister browser extension by hand in each browser you use; pages appear in search as soon as the extension records them. Any coding harness can also search your browsing history through the shared `hister` MCP server (see [AI coding tools](harness.md)).

Only the history database is backed up; the search index rebuilds on demand if restored.

## How it's built

- [Hister service and vhost](../../modules/web/hister.nix)
- [Shared agent MCP access](../../modules/ai/harness/harness.nix)
