# Download

Requests enter at Seerr for movies and TV, or at Shelfmark for books and audiobooks. The downloaders and indexers share one WireGuard namespace, so a dropped tunnel stops transfers instead of leaking them onto the home connection.

```mermaid
flowchart LR
  you(["You"])
  seerr["Seerr"]
  arr["Radarr, Sonarr,<br/>Lidarr and Readarr"]
  prowlarr["Prowlarr"]
  flaresolverr["FlareSolverr"]
  trans["Transmission"]
  shelf["Shelfmark"]
  library[("Library folders<br/>see Watch")]
  audiolib["Audiobookshelf library"]
  shelfdir["Downloads/Shelfmark"]
  calibre["Calibre library<br/>see Watch"]

  you -->|"requests a movie or show"| seerr
  seerr -->|"sends approved requests to Radarr and Sonarr"| arr
  you -->|"searches music and books in Lidarr and Readarr"| arr
  you -->|"searches books and audiobooks"| shelf
  you -->|"adds indexers and app connections in Prowlarr"| prowlarr
  prowlarr -->|"syncs indexers to Radarr, Sonarr, Lidarr and Readarr"| arr
  prowlarr -->|"sends challenged searches"| flaresolverr
  shelf -->|"sends challenged searches"| flaresolverr
  arr -->|"queues torrents in Transmission"| trans
  shelf -->|"queues torrents in Transmission"| trans
  trans -->|"saves completed downloads"| library
  arr -->|"imports finished downloads into their folders"| library
  shelf -->|"writes organized audiobooks"| audiolib
  shelf -->|"writes ebooks"| shelfdir
  shelfdir -.- g1["GAP: downloaded ebooks never reach Calibre"]:::gap
  g1 -.- calibre
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Seerr | Movie and TV requests at request.homehub.tv; approved requests go to Radarr and Sonarr. | [`modules/services/seerr.nix`](../../modules/services/seerr.nix) |
| Arr apps | Prowlarr, Sonarr, Radarr, Readarr, Lidarr and Bazarr find releases, import media and fetch subtitles. | [`modules/services/arr-stack.nix`](../../modules/services/arr-stack.nix) |
| FlareSolverr | One instance solves browser challenges for Prowlarr and Shelfmark; both modules enable it. | [`modules/services/arr-stack.nix`](../../modules/services/arr-stack.nix) |
| Transmission | Torrent client for the Arr apps and Shelfmark, saving downloads under `/mnt/media/Downloads`. | [`modules/services/transmission.nix`](../../modules/services/transmission.nix) |
| Shelfmark | Book and audiobook search at shelfmark.homehub.tv; ebooks go to `Downloads/Shelfmark`, audiobooks under AudioBookShelf. | [`modules/services/shelfmark.nix`](../../modules/services/shelfmark.nix) |
| VPN kill-switch | One WireGuard namespace holds the Arr apps, FlareSolverr, Shelfmark and Transmission, with no route outside the tunnel. | [`modules/services/transmission.nix`](../../modules/services/transmission.nix) |

## Arr apps and Seerr

Requests enter at Seerr for movies and TV; the Arr apps search and import the files.

- **What goes in:** Seerr movie and TV requests, your searches in Lidarr for music and Readarr for books, and indexers added in Prowlarr's UI.
- **What comes out:** releases queued in Transmission, finished downloads imported into the library folders set in each app's UI, and subtitles from Bazarr.
- **Who uses it:** the household through Seerr for movies and TV, and you in Lidarr and Readarr.
- **What it relies on:** indexer, download client and root folder settings stored in each app's UI, plus the VPN tunnel.

## Shelfmark

Shelfmark is a separate path for books and audiobooks.

- **What goes in:** your searches, challenged pages through FlareSolverr, and torrents through Transmission.
- **What comes out:** ebooks in `Downloads/Shelfmark`; audiobooks organized by author and title under `AudioBookShelf/Books`, where Audiobookshelf reads them; torrents in `Downloads/books`. Nix sets the destinations; download-client details live in its UI.
- **Who uses it:** you.

## Transmission

Transmission downloads torrents for both paths and is driven by the apps, not by hand.

- **What goes in:** torrents queued by the Arr apps and Shelfmark.
- **What comes out:** completed files under `/mnt/media/Downloads`; it seeds to ratio and idle limits and uses a blocklist. It has no page of its own.
- **Who uses it:** the Arr apps and Shelfmark.
- **What it relies on:** the media mount and the VPN tunnel.

## VPN kill-switch

A dropped tunnel stops downloads instead of leaking them onto the home connection.

- **What goes in:** the Arr apps, FlareSolverr, Shelfmark and Transmission run in one WireGuard namespace with no route except the tunnel. Seerr and the playback apps stay outside.
- **How you still reach them:** Nginx proxies the Arr and Shelfmark pages to the namespace over the bridge, so pages stay up while transfers stop.
- **Who uses it:** you through those pages, and the download clients inside.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Downloaded ebooks never reach Calibre | Shelfmark writes ebooks to `Downloads/Shelfmark`; the link to Calibre-Web is only a button, so Calibre-Web and Kobo never see the file until you import it. | Watch `Downloads/Shelfmark` and send new files to Calibre's add-book endpoint, or import them through Hermes's `reading` skill. |
