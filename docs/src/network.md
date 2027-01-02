# Network and sign-in

One NAS front door and one Authelia account gate most apps; others keep their own login.

```mermaid
flowchart LR
    person["Phone or desk"]
    tailscale["Tailscale<br/>NAS advertises LAN route"]
    dns["Unbound DNS on NAS<br/>blocks ads · homehub.tv → NAS"]
    nginx["Nginx on NAS<br/>wildcard HTTPS"]
    auth["Authelia<br/>one account"]
    sso["Apps behind SSO<br/>Paperless · Grafana · Syncthing<br/>Excalidraw · Hindsight · Uptime Kuma · Arr"]
    oidc["Apps using Authelia OIDC<br/>Mealie · Horae"]
    own["Apps with own login<br/>Home Assistant · Immich · Jellyfin<br/>Navidrome · Langfuse · more"]
    vault["Vaultwarden<br/>invited accounts"]
    remote["SSH and Fail2ban<br/>blocks repeat failures"]
    dev["dev-port<br/>temporary preview link"]
    grok["Grok Bot device<br/>on the tailnet"]
    homepage["Homepage<br/>dashboard at homehub.tv"]
    checker["App checker on NAS<br/>blackbox probes each minute"]
    opening["Opening alerts<br/>notify you, no agent"]

    person -->|"at home queries"| dns
    person -->|"away from home connects through"| tailscale
    person -->|"opens SSH on"| remote
    tailscale -->|"reaches NAS resolver"| dns
    tailscale -->|"reaches NAS front door"| nginx
    grok -->|"reaches the board only, refused elsewhere"| nginx
    dns -->|"names homehub.tv for"| nginx
    nginx -->|"checks protected apps with"| auth
    auth -->|"allows signed-in requests to"| sso
    nginx -->|"passes Mealie and Horae to Authelia for login"| oidc
    auth -.->|"issues OIDC login for"| oidc
    nginx -->|"proxies to"| own
    nginx -->|"serves"| vault
    nginx -->|"serves homepage, and sends unknown names to it"| homepage
    dev -->|"adds a route to"| nginx
    vault -->|"failed logins blocked by"| remote
    checker -->|"opens every configured app through"| nginx
    checker -->|"also asks guarded apps with numeric upstreams directly"| sso
    checker -->|"fails to open for 5 or 10 minutes, alerts"| opening
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Remote access | Both hosts run OpenSSH and Tailscale; repeated failed logins are blocked, and the NAS advertises the home LAN route. | [networking.nix](../../modules/system/networking.nix), [vaultwarden.nix](../../modules/services/vaultwarden.nix) |
| DNS and ad-blocking | The NAS resolver serves home and tailnet, points `homehub.tv` at itself and blocks ad and malware domains. | [dns.nix](../../modules/system/dns.nix) |
| Nginx and certificates | The NAS terminates TLS with one wildcard certificate and routes each configured `*.homehub.tv` name to its app. Names with no app redirect to the homepage. The Grok Bot's tailnet device is refused everywhere except the board. | [nginx.nix](../../modules/system/nginx.nix) |
| App-opening checks | A blackbox exporter on the NAS opens every configured app name each minute; answers from 200 to 499 count as opening. Authelia-guarded apps with numeric upstreams are also asked directly, behind the login. | [nginx.nix](../../modules/system/nginx.nix) |
| Single sign-on | Authelia checks one account and sends protected names to its login; Mealie and Horae use its OpenID provider. | [authelia.nix](../../modules/system/authelia.nix) |
| Homepage | The dashboard at `homehub.tv` links apps in six groups and shows NAS resources and weather. | [homepage.nix](../../modules/services/homepage.nix) |
| Dev previews | `dev-port` picks a free port and prints a temporary HTTPS link at `dev-<port>.homehub.tv`. | [dev-ports.nix](../../modules/development/dev-ports.nix) |
| Vaultwarden | Self-hosted Bitwarden for invited accounts; sign-ups are closed and admin work uses the `vaultwarden` skill. | [vaultwarden.nix](../../modules/services/vaultwarden.nix) |

## How a request reaches an app

One wildcard front door carries every app.

- **What goes in:** a request to `*.homehub.tv` or a LAN name from home or the tailnet.
- **What comes out:** the NAS resolver points `homehub.tv` at its LAN address; Nginx serves HTTPS, forwards each configured name to its app and sends unconfigured names to the homepage.
- **Who uses it:** you and other LAN machines using the same resolver and shares. The Grok Bot device reaches only the board; Nginx refuses it at every other name.
- **What it relies on:** the NAS, Tailscale's LAN route away from home, and Cloudflare DNS renewal.

## App-opening checks

Every home app is opened each minute, so a broken front door or app warns you before you find it by hand.

- **What goes in:** each configured `homehub.tv` name opened through Nginx, plus a direct ask to each Authelia-guarded app with a numeric upstream.
- **What comes out:** `app-not-opening` after 10 minutes for one app, and `front-door-down` after 5 minutes when Nginx or the checker is down or most apps fail. Both alerts notify you only and start no agent; front-door-down replaces the single-app alerts.
- **Who uses it:** you, notified when an app stops opening. The checker's own visits stay out of the Nginx access log, so Grafana's traffic numbers stay real.
- **What it relies on:** the login answering for a guarded app proves nothing, so those apps are asked directly too. Syncthing's named upstreams are only checked up to its login.

## Who gets in

Most apps sit behind Authelia; the rest keep their own account, with two using Authelia as identity provider.

- **Behind Authelia single sign-on:** Paperless, Paperless-GPT, Tika, Grafana, Excalidraw, Hindsight, Uptime Kuma, Syncthing, and the Arr apps.
- **Through Authelia's identity provider:** Mealie and Horae.
- **Own login:** Vaultwarden, Home Assistant, Music Assistant, Immich, Dawarich, Actual Budget, Miniflux, Karakeep, Hister, Langfuse, OpenCode Web, Hermes, Jellyfin, Navidrome, Audiobookshelf, Calibre-Web, Seerr, Shelfmark and Msgboard.
- **Signed media links:** Langfuse's media storage name accepts only localhost, LAN and tailnet requests. See [Tracing](coding-agents.md#tracing).

## Single sign-on and passwords

One Authelia account is the front gate, while Vaultwarden is the vault for everything else.

- **What goes in:** your Authelia password for the single account, whose hash comes from SOPS, and Vaultwarden invitations.
- **What comes out:** a `homehub.tv` session for gated apps; Vaultwarden creates invited accounts on first visit, with no email.
- **Who uses it:** you and invited vault users; admin work uses the `vaultwarden` skill.
- **What it relies on:** SOPS for sessions and OpenID clients; without Tailscale, Bitwarden apps keep their cache and cannot sync.

## DNS and ad-blocking

The NAS resolver applies names and ad-blocking to your devices.

- **What goes in:** DNS queries from home devices and the tailnet.
- **What comes out:** recursive answers, `homehub.tv` pointed at the NAS, and ad and malware domains blocked from StevenBlack.
- **Who uses it:** home devices use the NAS for DNS; queries appear in Network Activity.
- **What it relies on:** the NAS resolver, the only resolver in the system, so when the NAS is down the house loses internet names. Tailscale's LAN route covers devices away from home.
- **What you can change:** the block list.

## Remote access

Away from home, Tailscale makes the LAN local.

- **What goes in:** a tailnet device with the NAS LAN route accepted.
- **What comes out:** LAN addresses and every `*.homehub.tv` app work as at home.
- **Who uses it:** your phone, laptop, and `ssh nas` or `ssh- nas` from Kitty.
- **What it relies on:** the NAS being online.
