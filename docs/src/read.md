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
  g1["GAP: Hermes cannot search browsing history"]:::gap
  g2["GAP: harnesses cannot read feeds"]:::gap
  g3["GAP: no regular Hermes brief<br/>of feeds and the world"]:::gap
  marks -->|"what you save teaches it your taste"| cur
  cur -->|"twice a day, marks read what is unlike your bookmarks"| feeds
  marks -->|"hourly"| triage
  triage -->|"files each link under a client service or CodyOS"| marks
  feeds -->|"reads"| hermes
  marks -->|"searches"| hermes
  notes -->|"searches"| hermes
  marks -->|"searches"| har
  hist -->|"searches"| har
  notes -->|"searches"| har
  hist -.- g1
  g1 -.- hermes
  feeds -.- g2
  g2 -.- har
  feeds -.- g3
  g3 -.- hermes
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Feeds and curator | Miniflux serves RSS at `rss.homehub.tv`, and a twice-daily curator marks entries unlike your bookmarks read. | [`modules/services/miniflux.nix`](../../modules/services/miniflux.nix) |
| Bookmarks and sorter | Karakeep saves and summarizes links, and an hourly Laya classifier files them under an agency service or CodyOS candidates. | [`modules/services/karakeep.nix`](../../modules/services/karakeep.nix) |
| Browsing history | Hister records visited pages through a browser extension and serves semantic search. | [`modules/services/hister.nix`](../../modules/services/hister.nix) |
| Your notes | Obsidian vaults on the NAS, searched through QMD. | See [Notes](notes.md) |

## Feeds and curator

Feeds stay useful by keeping only what resembles what you save.

- **What goes in:** RSS subscriptions in Miniflux, Karakeep bookmarks as your taste, and local embeddings.
- **What comes out:** unread articles; twice a day the curator marks entries read when they are unlike your bookmarks. Your Hermes reads the same feeds through its reading skill. Harnesses cannot read feeds.
- **Who uses it:** you in Miniflux and your Hermes.
- **What it relies on:** if Miniflux stops, feeds are gone; without Karakeep or the embedding model, curation stops.
- **What you can change:** feeds in Miniflux; the curator schedule and threshold.

## Bookmarks and sorter

Bookmarks become a searchable library and a filing job that learns from your edits.

- **What goes in:** saved links; local summaries, tags and embeddings; Laya's answers on agency service and CodyOS.
- **What comes out:** searchable bookmarks with summaries and tags. Hourly, unclear answers leave a bookmark unfiled; clear answers add `Agency: <service>` or `CodyOS: candidates`. Writes add only, and your edits teach the classifier.
- **Who uses it:** you, every harness and your Hermes through the `karakeep` MCP server.
- **What it relies on:** if Karakeep stops, saving and search fail; without Laya or local models the sorter stops while bookmarks still save.
- **What you can change:** inference settings, classifier descriptions, schedule and limits.

## Browsing history

Hister keeps pages you visited without bookmarking them, searchable by meaning.

- **What goes in:** pages recorded by the Hister browser extension, installed by hand in each browser.
- **What comes out:** search at `hister.homehub.tv` and an MCP endpoint that every harness receives; your Hermes does not.
- **Who uses it:** every harness and you. The database is backed up and the search index rebuilds on demand.
- **What it relies on:** if Hister or its extension stops recording, new pages do not enter; without its embedding model semantic search stops. A rotated access token restarts Hister at the next switch, so harnesses keep searching with the new token.
- **What you can change:** Hister settings and the MCP client.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Hermes cannot search Hister browsing history. | Hermes cannot find a page you visited without bookmarking it; it sees bookmarks, notes and feeds only. | Register Hister's MCP endpoint in Hermes with the existing access token. |
| Harnesses cannot read Miniflux feeds. | Coding agents cannot check what your feeds show; they see bookmarks, history and notes only. | Give harnesses Miniflux access through a shared MCP server or the reading skill's feed section. |
| No regular Hermes brief of your feeds and the world. | You check feeds and wider news yourself, with no scheduled summary from Hermes. | Schedule the brief as a Hermes job; it is not Nix code. |

Hister already offers an MCP endpoint that Hermes can register with HTTP headers, and Miniflux's API and key already reach Hermes through its reading skill. Sharing that endpoint or the skill's feed part with harnesses closes the first two gaps. The brief needs a scheduled Hermes job, not new Nix code.
