# Services

Self-hosted NAS services and agent integrations, grouped by the purpose aspect each joins. See [AGENTS.md](AGENTS.md) for service module rules.

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/miniflux-curator](https://github.com/Cody-W-Tucker/miniflux-curator) | Curates Miniflux RSS feeds into Karakeep | [miniflux.nix](miniflux.nix) |
| [numtide/horae](https://github.com/numtide/horae) | Time-tracking server and agent integration | [horae.nix](horae.nix), [horae/](horae/) |
| [Maroka-chan/VPN-Confinement](https://github.com/Maroka-chan/VPN-Confinement) | WireGuard network namespace confinement for downloaders | [media-library.nix](media-library.nix) |
| [numtide/llm-agents.nix](https://github.com/numtide/llm-agents.nix) | Packages `qmd` and `firecrawl-local` | [qmd.nix](qmd.nix), [firecrawl.nix](firecrawl.nix) |
| [huggingface/msgboard](https://github.com/huggingface/msgboard) | Agent/human channels, threads, and tasks ([package.nix](../../packages/msgboard/package.nix)) | [msgboard.nix](msgboard.nix) |
| [Naunter/BT_BlockLists](https://github.com/Naunter/BT_BlockLists) | Transmission peer blocklist | [transmission.nix](transmission.nix) |

## Services by purpose

| Purpose | Modules | Book |
| --- | --- | --- |
| `reading` | [miniflux.nix](miniflux.nix), [karakeep.nix](karakeep.nix) ([_karakeep-triage/](_karakeep-triage/)), [hister.nix](hister.nix) | [reading.md](../../docs/src/reading.md) |
| `work` | [paperless.nix](paperless.nix), [paperless-gpt.nix](paperless-gpt.nix), [tika.nix](tika.nix), [horae.nix](horae.nix) ([horae/](horae/)), [excalidraw.nix](excalidraw.nix), [msgboard.nix](msgboard.nix), [msgboard-grokbot-relay.nix](msgboard-grokbot-relay.nix) ([_msgboard-grokbot-relay.py](_msgboard-grokbot-relay.py)), [uptime-kuma.nix](uptime-kuma.nix) | [work.md](../../docs/src/work.md) |
| `home` | [home-assistant.nix](home-assistant.nix), [mealie.nix](mealie.nix), [actual-budget.nix](actual-budget.nix), [immich.nix](immich.nix), [dawarich.nix](dawarich.nix) | [home.md](../../docs/src/home.md) |
| `media` | [jellyfin.nix](jellyfin.nix), [navidrome.nix](navidrome.nix), [audiobookshelf.nix](audiobookshelf.nix), [calibre.nix](calibre.nix), [castsponsorskip.nix](castsponsorskip.nix), [media-library.nix](media-library.nix) | [media.md](../../docs/src/media.md) |
| `media-downloads` | [seerr.nix](seerr.nix), [shelfmark.nix](shelfmark.nix), [arr-stack.nix](arr-stack.nix), [transmission.nix](transmission.nix), [media-library.nix](media-library.nix) | [media-downloads.md](../../docs/src/media-downloads.md) |
| `knowledge` | [qmd.nix](qmd.nix) | [knowledge.md](../../docs/src/knowledge.md) |
| `personal-assistants` | [firecrawl.nix](firecrawl.nix) | [personal-assistants.md](../../docs/src/personal-assistants.md) |
| `network` | [homepage.nix](homepage.nix), [vaultwarden.nix](vaultwarden.nix) | [network.md](../../docs/src/network.md) |
