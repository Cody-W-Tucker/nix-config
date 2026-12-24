# Home dashboard and web apps

Every NAS web app sits at `https://<name>.homehub.tv` with a valid certificate, reachable at home or over [Tailscale](networking.md).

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

Dedicated pages cover [Media](media.md), [Documents](documents.md), [Feeds and bookmarks](feeds-and-bookmarks.md), [Browsing history](browsing-history.md), [Passwords](passwords.md), [Hermes](hermes.md) and [Monitoring](monitoring.md).

## Dev-port previews

When you or an agent starts a temporary dev server on the NAS with `dev-port`, it gets a live HTTPS link at `https://dev-<port>.homehub.tv` with WebSocket support. You can preview it from any device at home or over Tailscale.

## Signing in (single sign-on)

Admin and personal tools — Paperless, Paperless-GPT, Grafana, Uptime Kuma, Excalidraw, Hindsight, Syncthing, the Arr media apps, Mealie and Horae — share one sign-in at [auth.homehub.tv](https://auth.homehub.tv) using your `codyt` system password.

Sign in once and the others open without asking again, with three small differences:

- **Uptime Kuma** still displays its own login screen after passing single sign-on.
- **Horae** shows its own screen first; start sign-in there to continue through `auth.homehub.tv`.
- **Mealie** redirects straight to `auth.homehub.tv` (creating your account on first sign-in); append `?direct=1` for its local login screen instead.

Homepage asks for no login. Vaultwarden, Home Assistant, Jellyfin, Hister, Karakeep (sign-ups closed) and Jordan's Hermes keep their own accounts.

## How it's built

- [Homepage dashboard](../../modules/web/homepage.nix)
- [Nginx reverse proxy and certificates](../../modules/web/nginx.nix)
- [Authelia single sign-on](../../modules/web/authelia.nix)
- [Dev-port HTTPS previews](../../modules/web/dev-ports.nix)
- [Web app modules](../../modules/web/)
