# Watch

One media library under `/mnt/media` feeds separate NAS apps: Jellyfin for video, Navidrome for music, Audiobookshelf for audiobooks and podcasts, and Calibre-Web for books. Music Assistant and CastSponsorSkip add playback around the house, while the library sits outside nightly backups; Cody's Hermes reads the library files, Jordan's cannot.

```mermaid
flowchart LR
  you(["You"])
  library[("Media folders<br/>/mnt/media")]
  jellyfin["Jellyfin"]
  navidrome["Navidrome"]
  audiobookshelf["Audiobookshelf"]
  calibre["Calibre-Web"]
  ma["Music Assistant<br/>see Home"]
  cast["CastSponsorSkip"]
  tv["Cast TV on the home network"]
  spon["SponsorBlock"]
  speakers["Speakers around the house"]
  kobo["Kobo"]

  you -->|"watches movies and TV"| jellyfin
  library -->|"provides Movies and TV Shows"| jellyfin
  you -->|"plays music in Feishin"| navidrome
  library -->|"provides Music"| navidrome
  you -->|"listens on phone or browser"| audiobookshelf
  library -->|"provides AudioBookShelf/Books"| audiobookshelf
  you -->|"reads books in the browser"| calibre
  library -->|"provides Books"| calibre
  calibre -->|"syncs books"| kobo
  navidrome -->|"streams when linked in Music Assistant"| ma
  audiobookshelf -->|"provides audiobooks when linked"| ma
  ma -->|"plays on speakers"| speakers
  you -->|"casts YouTube"| tv
  cast -->|"watches playback, mutes ads and seeks past sponsor segments"| tv
  cast -->|"fetches segment timestamps"| spon
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Media folders | One `/mnt/media` tree with Movies, TV Shows, Music, Books, AudioBookShelf, Channels and Downloads; not backed up. | [`modules/services/media.nix`](../../modules/services/media.nix) |
| Jellyfin | Movies and TV at media.homehub.tv with hardware transcoding; libraries live in its UI. The household watches on browser, TV, phone and the beast media picker. | [`modules/services/jellyfin.nix`](../../modules/services/jellyfin.nix) |
| Navidrome | Music from `/mnt/media/Music` at music.homehub.tv; Feishin on beast and the browser play it. Music Assistant can read it when linked. | [`modules/services/navidrome.nix`](../../modules/services/navidrome.nix) |
| Audiobookshelf | Audiobooks and podcasts at audiobooks.homehub.tv; library folders live in its UI. Shelfmark writes audiobooks under `AudioBookShelf/Books`; you listen on phone, browser or the beast picker. | [`modules/services/audiobookshelf.nix`](../../modules/services/audiobookshelf.nix) |
| Calibre-Web | Books from `/mnt/media/Books` at books.homehub.tv with Kobo sync; Cody's Hermes can import books into Calibre. | [`modules/services/calibre.nix`](../../modules/services/calibre.nix) |
| CastSponsorSkip | Watches Cast devices on the home LAN and skips SponsorBlock segments on YouTube. | [`modules/services/castsponsorskip.nix`](../../modules/services/castsponsorskip.nix) |

## Media folders

The library is one tree without a backup, so losing the disk means re-downloading it.

- **What goes in:** downloads, books added through Calibre-Web or Hermes, audiobooks from Shelfmark, and uploads. The tree is group-writable by `media`.
- **What comes out:** Jellyfin reads Movies and TV Shows, Navidrome reads Music, Audiobookshelf reads AudioBookShelf, and Calibre-Web reads Books; each app points at subfolders in its UI.

## Calibre-Web

Calibre-Web is the bookshelf and the Kobo sync path.

- **What goes in:** books added through Calibre-Web, or imported by Cody's Hermes. The library is `/mnt/media/Books`.
- **What comes out:** browser reading and Kobo sync. Cody's Hermes uses the `reading` skill to add an EPUB to Calibre and put it on the Reading shelf; Jordan's Hermes does not get that.
- **What it relies on:** the Calibre library. The same Hermes skill also reads Miniflux feeds, covered on [Read](read.md).

Books Shelfmark downloads do not reach here; see [Download](download.md#gaps).

## CastSponsorSkip

CastSponsorSkip fixes YouTube playback on the TV without an app.

- **What goes in:** Cast devices found on the home LAN, and their YouTube playback.
- **What comes out:** it fetches SponsorBlock segment timestamps, seeks past sponsored segments, mutes YouTube ads and presses skip when available. It has no UI.
- **Who uses it:** anyone casting YouTube on the home LAN.

## Music Assistant

Music Assistant, set up on [Home](home.md), is the other music player.

- **What comes out:** music on the speakers configured in its UI; its Navidrome and AudioBookshelf integrations are enabled, so it can read both libraries when you link them.
