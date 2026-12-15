# Browsing history (Hister)

Hister on the NAS keeps every page you visit. Search it at [hister.homehub.tv](https://hister.homehub.tv).

## Search your history

Open [hister.homehub.tv](https://hister.homehub.tv) and sign in. Hister keeps its own sign-in, separate from [single sign-on](single-sign-on.md).

Install the Hister browser extension by hand in each browser you use. Pages appear in search after the extension records them.

Ask any coding agent to search your history. All clients share the `hister` server. See [AI coding tools](harness.md).

Only the history database is backed up. The search index rebuilds with `hister reindex` on the NAS.

## Changing it

| To change | Edit |
| --- | --- |
| Hister, its vhost and its card | [`hister.nix`](../../modules/web/hister.nix) |
| Agent access | [`harness.nix`](../../modules/ai/harness/harness.nix) |
