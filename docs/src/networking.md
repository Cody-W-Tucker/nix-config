# Networking, DNS and VPN

At home, the NAS resolves `homehub.tv` names and blocks ad and malware domains. Away from home, Tailscale brings the whole LAN and every web app with you.

## Home LAN, DNS and remote access

| Where | What works |
| --- | --- |
| Home LAN | `nas`, `beast` and every `https://<app>.homehub.tv` address, with ad and malware domains blocked automatically. |
| Away (Tailscale) | The NAS routes the home LAN, so LAN addresses and `homehub.tv` apps work just like at home. |
| SSH | Key-only login (`ssh nas`, or `ssh- nas` from Kitty for clipboard integration). |

Syncthing web interfaces and the NAS Nix binary cache are reachable over Tailscale only. On the NAS, five failed SSH logins ban a non-LAN address for 24 hours (growing up to 7 days on repeats); LAN addresses are never banned.

## Media VPN kill-switch

Transmission, the Arr apps and Shelfmark reach the internet exclusively through a WireGuard VPN tunnel. If the tunnel drops, downloads stop cleanly without ever leaking onto the home connection, while their web interfaces stay reachable at `https://<app>.homehub.tv`.

## NAS Nix binary cache

Because the NAS prebuilds both hosts overnight and serves a signed binary cache over Tailscale, running `update` on beast normally downloads prebuilt packages instead of compiling them locally.

## How it's built

- [SSH, firewall, fail2ban and Tailscale](../../modules/networking/networking.nix)
- [Unbound DNS and ad-blocking](../../modules/networking/dns.nix)
- [Media VPN tunnel](../../modules/media/transmission.nix)
- [NAS binary cache](../../modules/nix/binary-cache.nix)
- [Host network addresses](../../modules/hosts/nas.nix)
