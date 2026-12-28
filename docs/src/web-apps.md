# Home dashboard and web apps

Every NAS web app sits at `https://<name>.homehub.tv` with a valid certificate, reachable at home or over [Tailscale](networking.md).

The dashboard groups its app links by purpose: Home, Work, Watch, Read, Download and System. Watch holds the media players, while Download holds the request apps and the Arr apps that fetch media.

## Everyday apps

| App | URL | Purpose |
| --- | --- | --- |
| Homepage | [homehub.tv](https://homehub.tv) | Dashboard with app links, host health and weather |
| Mealie | [mealie.homehub.tv](https://mealie.homehub.tv) | Recipes and meal plans |
| Actual Budget | [budget.homehub.tv](https://budget.homehub.tv) | Household budget |
| Immich | [photos.homehub.tv](https://photos.homehub.tv) | Photos and videos |
| Dawarich | [tracker.homehub.tv](https://tracker.homehub.tv) | Location history |
| Home Assistant | [home-assistant.homehub.tv](https://home-assistant.homehub.tv) | Home automation |
| Music Assistant | [music-assistant.homehub.tv](https://music-assistant.homehub.tv) | Whole-home music playback |
| Excalidraw | [draw.homehub.tv](https://draw.homehub.tv) | Whiteboard |
| Horae | [time.homehub.tv](https://time.homehub.tv) | Time tracking |
| Msgboard | [board.homehub.tv](https://board.homehub.tv) | Message board |

Dedicated pages cover [Media](media.md), [Documents](documents.md), [Context sources](context-sources.md), [Passwords](passwords.md), [Hermes](hermes.md) and [Monitoring](monitoring.md).

## Dev-port previews

When you or an agent starts a temporary dev server on the NAS with `dev-port`, it gets a live HTTPS link at `https://dev-<port>.homehub.tv` with WebSocket support. You can preview it from any device at home or over Tailscale.

## Signing in (single sign-on)

Sign in once at [auth.homehub.tv](https://auth.homehub.tv) with your `codyt` system password to unlock the protected apps below that use single sign-on:

| Sign-in behavior | Apps |
| --- | --- |
| **Seamless SSO** *(opens straight away after one sign-in)* | Paperless, Paperless-GPT, Grafana, Excalidraw, Hindsight, Syncthing, Arr media apps |
| **SSO + app screen** | Uptime Kuma *(shows its own login after SSO)*; Horae *(starts on its screen, then continues at `auth.homehub.tv`)* |
| **SSO with local fallback** | Mealie *(auto-redirects to `auth.homehub.tv` and creates your account on first login; append `?direct=1` for local login)* |
| **Own account** | Vaultwarden, Home Assistant, Jellyfin, Hister, Karakeep *(sign-ups closed)*, Jordan's Hermes |
| **No login** | Homepage |
| **Board tokens** *(signs in with the board's own tokens, not single sign-on)* | Msgboard |

## How it's built

- [Homepage dashboard](../../modules/web/homepage.nix)
- [Nginx reverse proxy and certificates](../../modules/web/nginx.nix)
- [Authelia single sign-on](../../modules/web/authelia.nix)
- [Dev-port HTTPS previews](../../modules/web/dev-ports.nix)
- [Message board](../../modules/web/msgboard.nix)
- [Web app modules](../../modules/web/)
