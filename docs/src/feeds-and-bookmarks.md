# Feeds and bookmarks

RSS feeds live in Miniflux at [rss.homehub.tv](https://rss.homehub.tv), and bookmarks live in Karakeep at [karakeep.homehub.tv](https://karakeep.homehub.tv). Local models on the NAS summarize, curate and file items automatically.

## Reading and saving

- **Miniflux:** Subscribe and read RSS feeds. Twice daily (07:15 and 23:15), a curator compares unread articles against your bookmarks and marks unrelated items read (still visible under *Read* before 48-hour cleanup).
- **Karakeep:** Save links and images. Shortly after saving, the NAS adds a summary, automatic tags and image descriptions.

## Automatic bookmark sorting

At half past each hour, the NAS sorts newly summarized bookmarks into two kinds of lists without changing existing tags or removing list entries:

| In Karakeep | Means |
| --- | --- |
| *Agency: \<service\>* list | Worth inspecting for that specific Agency service (at most one per bookmark). |
| *CodyOS: candidates* list | Contains something specific CodyOS could adopt or adapt. |

A local classifier runs first and falls back to a cloud decision model when unsure. If neither is confident, the bookmark stays unsorted so you see the highest-signal items to file by hand.

## Teaching the classifier by curating

The lists are yours to curate. Moving a bookmark into or out of an *Agency* list or *CodyOS: candidates* teaches the classifier your decision on the next run.

Curated bookmarks are never re-sorted or put back after you remove them. Bookmarks you leave untouched teach nothing.

## How it's built

- [Miniflux and feed curator](../../modules/feeds/miniflux.nix)
- [Karakeep bookmarks](../../modules/web/karakeep.nix)
- [Hourly bookmark triage](../../modules/feeds/karakeep-triage.nix)
- [Local NAS models and classifiers](../../modules/ai/llama-swap/llama-swap.nix)
