# Context sources

Your feeds, bookmarks, browsing history and notes feed both your own reading and every coding agent's research. Whenever you say "I saw something the other day about X, can you find it?", your agents search these sources automatically.

## Available sources

| Source | URL | What it holds and how agents use it |
| --- | --- | --- |
| **Karakeep** *(bookmarks)* | [karakeep.homehub.tv](https://karakeep.homehub.tv) | Saved links, summaries and tags. Coding agents search it via the `karakeep` MCP server. |
| **Hister** *(browsing history)* | [hister.homehub.tv](https://hister.homehub.tv) | Every page your browsers record via the Hister extension (separate sign-in). Agents search it via `hister` MCP to recall pages you read without bookmarking. |
| **Miniflux** *(RSS feeds)* | [rss.homehub.tv](https://rss.homehub.tv) | Subscribed RSS feeds curated twice daily against your bookmarks. Hermes checks unread items on demand. |
| **Obsidian notes** *(QMD)* | `~/Knowledge` | Indexed Markdown notes searchable by coding agents (`qmd` MCP) and Hermes. |

## How feeds and bookmarks stay curated

- **Twice-daily feed curation (07:15 and 23:15):** A local curator compares unread Miniflux articles against your Karakeep bookmarks and marks unrelated articles read (still visible under *Read* before 48-hour cleanup).
- **Automatic summaries:** Saving a link or image in Karakeep adds a local AI summary, tags and image descriptions shortly afterward.
- **Hourly bookmark sorting:** Every hour, newly summarized bookmarks are filed into *Agency: \<service\>* lists (at most one) and *CodyOS: candidates* without altering existing tags. A local classifier runs first and falls back to a cloud model when unsure; uncertain items stay unsorted for your hand curation.
- **Learning from your edits:** Moving a bookmark into or out of an *Agency* list or *CodyOS: candidates* teaches the classifier on the next run. Curated items are never re-sorted or put back.

## Browsing history notes

Install the Hister browser extension by hand in each browser you use so pages enter search automatically. Only the Hister database is backed up; its search index rebuilds on demand if restored.

## How it's built

- [Karakeep bookmarks](../../modules/web/karakeep.nix)
- [Hourly bookmark triage](../../modules/feeds/karakeep-triage.nix)
- [Miniflux feed curator](../../modules/feeds/miniflux-curator.nix)
- [Hister browsing history](../../modules/web/hister.nix)
- [Shared agent MCP access](../../modules/ai/harness/harness.nix)
- [Local NAS models and classifiers](../../modules/ai/llama-swap/llama-swap.nix)
