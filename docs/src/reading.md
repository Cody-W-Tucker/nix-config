# Read

Feeds, bookmarks and browsing history live on the NAS and feed your reading and agent research. Each source reaches a different mix of agents.

```mermaid
flowchart LR
  feeds["Miniflux<br/>feeds"]
  marks["Karakeep<br/>bookmarks"]
  hist["Hister<br/>pages you visited"]
  notes["Your notes<br/>see the Notes page"]
  cur["Feed curator"]
  triage["Bookmark sorter"]
  hermes{{"Your Hermes"}}
  har{{"Any harness"}}
  g1["GAP: harnesses cannot read feeds"]:::gap
  g2["GAP: no regular Hermes brief<br/>of feeds and the world"]:::gap
  marks -->|"what you save teaches it your taste"| cur
  cur -->|"twice a day, marks read what is unlike your bookmarks"| feeds
  marks -->|"hourly"| triage
  triage -->|"files each link under a client service or CodyOS"| marks
  feeds -->|"reads"| hermes
  marks -->|"searches"| hermes
  notes -->|"searches"| hermes
  marks -->|"searches"| har
  notes -->|"searches"| har
  hist -->|"searches"| hermes
  feeds -.- g1
  g1 -.- har
  feeds -.- g2
  g2 -.- hermes
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Feeds and curator | Miniflux serves RSS at `rss.homehub.tv`, and a curator at 07:15 and 23:15 marks entries unlike your bookmarks read. | [`modules/services/miniflux.nix`](../../modules/services/miniflux.nix) |
| Bookmarks and sorter | Karakeep saves and summarizes links, and an hourly Laya classifier files them under an agency service or CodyOS candidates. | [`modules/services/karakeep.nix`](../../modules/services/karakeep.nix) |
| Browsing history | Hister records visited pages through a browser extension and serves semantic search to you and your Hermes. | [`modules/services/hister.nix`](../../modules/services/hister.nix) |
| Your notes | Obsidian vaults on the NAS, searched through QMD. | See [Notes](knowledge.md) |

## Feeds and curator

Feeds stay useful by keeping only what resembles what you save.

- **What goes in:** RSS subscriptions in Miniflux, Karakeep bookmarks as your taste, and local embeddings.
- **What comes out:** unread articles; twice a day the curator marks entries read when they are unlike your bookmarks. Your Hermes reads the same feeds through its reading skill.
- **Who uses it:** you in Miniflux and your Hermes.
- **What it relies on:** if Miniflux stops, feeds are gone; without Karakeep or the embedding model, curation stops.
- **What you can change:** feeds in Miniflux; the curator schedule and threshold.

## Bookmarks and sorter

Bookmarks become a searchable library and a filing job that learns from your edits.

- **What goes in:** saved links; local summaries, tags and embeddings; Laya's answers on agency service and CodyOS.
- **What comes out:** searchable bookmarks with summaries and tags. Hourly, unclear answers leave a bookmark unfiled; clear answers add `Agency: <service>` or `CodyOS: candidates`. Writes add only, and your edits teach the classifier.
- **Who uses it:** you, every harness and your Hermes through the `karakeep` MCP server.
- **What it relies on:** if Karakeep stops, saving and search fail; without Laya or local models the sorter stops while bookmarks still save. A partly saved set of teaching labels is retried next run, not recorded as filed.
- **What you can change:** inference settings, classifier descriptions, schedule and limits.

## Browsing history

Hister keeps pages you visited without bookmarking them, searchable by meaning.

- **What goes in:** pages recorded by the Hister browser extension, installed by hand in each browser.
- **What comes out:** search at `hister.homehub.tv` and an MCP endpoint your Hermes uses to search.
- **Who uses it:** you search it, and your Hermes searches it read-only when you mention a page you saw earlier. The database is backed up and the search index rebuilds on demand.
- **What it relies on:** if Hister or its extension stops recording, new pages do not enter; without its embedding model semantic search stops. A rotated access token restarts Hister at the next switch; your Hermes searches with that same token.
- **What you can change:** Hister settings and the MCP client.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Harnesses cannot read Miniflux feeds. | Coding agents cannot check what your feeds show; they see bookmarks and notes only. | Give harnesses Miniflux access through a shared MCP server or the reading skill. |
| No regular Hermes brief of your feeds and the world. | You check feeds and wider news yourself, with no scheduled summary from Hermes. | Schedule the brief as a Hermes job; it is not Nix code. |

Miniflux's API and key already reach Hermes through its reading skill. Sharing that skill with harnesses closes the feed gap. The brief needs a scheduled Hermes job, not new Nix code.
