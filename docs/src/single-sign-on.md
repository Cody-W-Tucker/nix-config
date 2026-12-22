# Single sign-on

One sign-in covers the admin web apps. Sign in once at any protected app, and the others open without asking again.

## Sign in

A protected app from the list below sends you to [auth.homehub.tv](https://auth.homehub.tv). Sign in as `codyt` with the system password, and the app opens. The other protected apps then open without asking again. Homepage asks for nothing. Vaultwarden, Home Assistant, Jellyfin, and the other apps keep their own sign-in.

## Protected apps

| App | URL |
| --- | --- |
| Sonarr, Radarr, Readarr, Lidarr, Bazarr, Prowlarr | `https://<app>.homehub.tv` (for example [sonarr.homehub.tv](https://sonarr.homehub.tv)) |
| Syncthing | [beast-syncthing.homehub.tv](https://beast-syncthing.homehub.tv), [nas-syncthing.homehub.tv](https://nas-syncthing.homehub.tv) |
| Uptime Kuma | [uptime.homehub.tv](https://uptime.homehub.tv) |
| Excalidraw | [draw.homehub.tv](https://draw.homehub.tv) |
| Hindsight | [memory.homehub.tv](https://memory.homehub.tv) |
| Paperless, Paperless-GPT | [paperless.homehub.tv](https://paperless.homehub.tv), [paperless-gpt.homehub.tv](https://paperless-gpt.homehub.tv) |
| Grafana | [monitoring.homehub.tv](https://monitoring.homehub.tv) |
| Horae | [time.homehub.tv](https://time.homehub.tv) |
| Mealie | [mealie.homehub.tv](https://mealie.homehub.tv) |

After a single sign-in, Sonarr, Radarr, Readarr, Lidarr, Prowlarr, Bazarr, Paperless, and Grafana open straight away with no second login. Uptime Kuma still shows its own login screen.

Horae differs from the other protected apps. It shows its own sign-in screen first. You start sign-in on that screen, then continue at [auth.homehub.tv](https://auth.homehub.tv).

Opening Mealie sends you straight to [auth.homehub.tv](https://auth.homehub.tv). A first sign-in creates your Mealie account. Adding `?direct=1` to the Mealie URL shows its own sign-in screen instead.

## Changing it

| To change | Edit |
| --- | --- |
| Sign-in, session | [`authelia.nix`](../../modules/web/authelia.nix) |
| Whether an app is protected | The app's file, for example [`arr-stack.nix`](../../modules/media/arr-stack.nix) |
| How a vhost opts in | [`nginx.nix`](../../modules/web/nginx.nix) |
