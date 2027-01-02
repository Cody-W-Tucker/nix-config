# CodyOS manual

Write for Cody: a capable NixOS user whose system has grown past what one person can hold in their head. Use "beast" and "the NAS" in prose, `beast` and `nas` in code.
Name the host a part runs on whenever the two hosts differ. The book is public: leave out names of clients and family, addresses that are not already published, and any weakness an attacker could use.

## Pages

What Cody does:

- `coding-agents.md`: Building with coding agents, what they share, and where their work goes, including review, traces and the Inbox.
- `personal-assistants.md`: Handing things off to Cody's and Jordan's Hermes, what each can reach, their memory and their voice.
- `voice.md`: Cody's own dictation, meetings and screen markup.
- `development.md`: Changing a file by hand, asking for help inside it, and committing it.
- `knowledge.md`: Writing in Obsidian, and who can search it.
- `reading.md`: How feeds, bookmarks and browsing history feed each other and the agents.
- `work.md`: Documents, time, whiteboard and customers' websites.
- `home.md`: House, recipes, budget, photos and location.
- `media.md`: What plays the library, and where.
- `media-downloads.md`: A request's path to the library.
- `desktop.md`: Login, bar, notifications, everyday apps, shell and desk hardware.

What keeps it going:

- `local-models.md`: Which model does which job, and who depends on it.
- `system-updates.md`: A change's path to each machine, and what happens when it breaks.
- `monitoring.md`: Whether each machine is OK, and who hears about it.
- `backups.md`: What is copied where, and how it comes back.
- `network.md`: How a request reaches an app, and who gets in.

`docs/coverage.toml` requires a page for every aspect file. `except` is for plumbing that no purpose owns; a new feature never goes there.

## Say what is there

Cody reads a page to learn what the system does, and exclusions bury that.

- Under **Who uses it**, name who uses the part and what for. Leave out who does not, even when the separation was chosen.
- Something missing that Cody might act on is a row under `## Gaps`; keep it out of the rest of the page.
- Describe Jordan's Hermes by how she uses it, in general terms.
- Do state what stops working or is lost when a part fails.

## Verifying claims

- `meta.need` sentences and the configuration of both hosts are evidence, not text to copy.
- An aspect reaches a host only when something includes it. Use the `den-trace` skill when a map says which host runs a part.
- An app's connection to the harnesses or to Hermes is usually in the app's own file. Check both Hermes instances and both hosts before drawing who reaches what.
- `deja` holds why things are separate. Check it before calling a missing connection a gap.

Keep procedures in `.agents/skills/` (`backup-recovery`, `new-machine`, `hermes-ops`, `vaultwarden`), and Den layout in `modules/AGENTS.md`.

## Publishing

`nix build .#checks.x86_64-linux.docs` runs `kiwari docs check` as part of `nix flake check`.
[The docs workflow](../.github/workflows/docs.yml) publishes to GitHub Pages on pushes to `main`.
