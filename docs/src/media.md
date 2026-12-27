# Movies, music and books

The NAS hosts movies, TV, music, books and audiobooks. Open any app at home or over [Tailscale](networking.md).

## Watch, listen, read or request

| To | Open |
| --- | --- |
| Watch movies or TV | [Jellyfin](https://media.homehub.tv) |
| Listen to music | [Navidrome](https://music.homehub.tv) |
| Read or sync books to Kobo | [Calibre-Web](https://books.homehub.tv) |
| Listen to audiobooks | [Audiobookshelf](https://audiobooks.homehub.tv) |
| Request a movie or series | [Seerr](https://request.homehub.tv) |
| Find a book | [Shelfmark](https://shelfmark.homehub.tv) |

## Pick media from the keyboard on beast

Press `SUPER + Shift + Tab` on beast to pick Books, Podcasts, Music, Movies & TV or YouTube. The source you pick most often rises to the top.

- Books opens the Audiobookshelf books library, and Podcasts opens its latest episodes.
- Music opens Feishin, and Movies & TV opens Jellyfin.
- YouTube opens its home page.

Your pick opens on the media workspace, where each source fills the screen. The bar shows a different workspace icon for each source. Web sources open as Chromium web apps. Picking a source that is already open returns to its window. Opening a new source pauses what is playing.

Type text that matches no entry and the switcher searches YouTube for it.

When YouTube plays on a Cast TV on the home network, CastSponsorSkip automatically skips sponsor segments.

If media downloads stop while the apps still open, check the [media VPN](networking.md#media-vpn-kill-switch).

## How it's built

- [Jellyfin transcoding and server](../../modules/media/jellyfin.nix)
- [Shared media library](../../modules/media/media.nix)
- [Indexers, automation and subtitles](../../modules/media/arr-stack.nix)
- [CastSponsorSkip](../../modules/media/castsponsorskip.nix)
- [Other media apps](../../modules/media/)
- [Media switcher and app launcher](../../modules/graphical/launcher.nix)
