# Movies, music and books

The NAS hosts movies, TV, music, books and audiobooks. Open any app at home or over [Tailscale](networking.md).

## Watch, listen, read or request

| To | Open |
| --- | --- |
| Watch movies or TV | [Jellyfin](https://media.homehub.tv) |
| Listen to music | [Navidrome](https://music.homehub.tv) |
| Read or sync books to Kobo | [Calibre-Web](https://books.homehub.tv) |
| Listen to audiobooks | [Audiobookshelf](https://audiobookshelf.homehub.tv) |
| Request a movie or series | [Seerr](https://request.homehub.tv) |
| Find a book | [Shelfmark](https://shelfmark.homehub.tv) |

When YouTube plays on a Cast TV on the home network, CastSponsorSkip automatically skips sponsor segments.

If media downloads stop while the apps still open, check the [media VPN](networking.md#media-vpn-kill-switch).

## How it's built

- [Jellyfin transcoding and server](../../modules/media/jellyfin.nix)
- [Shared media library](../../modules/media/media.nix)
- [Indexers, automation and subtitles](../../modules/media/arr-stack.nix)
- [CastSponsorSkip](../../modules/media/castsponsorskip.nix)
- [Other media apps](../../modules/media/)
