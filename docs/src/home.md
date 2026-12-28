# Home

Home Assistant, Mealie, Actual Budget, Immich and Dawarich cover the house, and only Home Assistant acts on physical devices. Both Hermes assistants reach Home Assistant, Mealie and Actual Budget. Only Cody's Hermes reaches Dawarich, and neither reaches Immich.

```mermaid
flowchart LR
  assistants{{"Hermes assistants<br/>Cody and Jordan"}}
  you(["You"])
  phones["Phones"]
  ha["Home Assistant"]
  mealie["Mealie"]
  actual["Actual Budget"]
  immich["Photos (Immich)"]
  dawarich["Dawarich"]
  cody{{"Cody's Hermes"}}
  ma["Music Assistant<br/>see Watch"]
  devices["Lights, climate,<br/>speakers and TVs"]

  you -->|"controls the house"| ha
  ha -->|"switches and reads devices"| devices
  you -->|"plays music"| ma
  ma -->|"plays on speakers around the house"| devices
  you -->|"plans meals"| mealie
  you -->|"tracks spending"| actual
  you -->|"views photos"| immich
  you -->|"looks back at places"| dawarich
  phones -->|"upload photos and videos"| immich
  phones -->|"send location history"| dawarich
  assistants -->|"controls the house and reads sensors"| ha
  assistants -->|"reads recipes and meal plans"| mealie
  assistants -->|"reads and edits the budget after asking"| actual
  cody -->|"looks up and corrects places and visits"| dawarich
  g1["GAP: Hermes cannot<br/>reach photos"]:::gap
  assistants -.- g1
  g1 -.- immich
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Home Assistant | Home automation at home-assistant.homehub.tv; both Hermes control it through the `ha_*` tools. | [`modules/services/home-assistant.nix`](../../modules/services/home-assistant.nix) |
| Music Assistant | Whole-home audio at music-assistant.homehub.tv; shares Home Assistant's module and is covered on Watch. | [`modules/services/home-assistant.nix`](../../modules/services/home-assistant.nix) |
| Mealie | Recipes and meal plans at mealie.homehub.tv; both Hermes read them through its API. | [`modules/services/mealie.nix`](../../modules/services/mealie.nix) |
| Actual Budget | Household budget at budget.homehub.tv; both Hermes use the `actual` CLI and ask before changing it. | [`modules/services/actual-budget.nix`](../../modules/services/actual-budget.nix) |
| Photos (Immich) | Photo and video library at photos.homehub.tv with NVIDIA acceleration; neither Hermes can reach it. | [`modules/services/photos.nix`](../../modules/services/photos.nix) |
| Dawarich | Location history at tracker.homehub.tv; Cody's Hermes can read and correct it. | [`modules/services/dawarich.nix`](../../modules/services/dawarich.nix) |

## Home Assistant

Home Assistant is the only app here that acts on the physical house.

- **What goes in:** devices, automations and integrations added in its UI; Nix supplies the base config and integration libraries.
- **What comes out:** controls and sensor readings for lights, climate, TVs and speakers. The libraries for Jellyfin, the Arr apps, Transmission, Seerr, Immich, AdGuard, Syncthing and Tailscale are installed, so those integrations can be added.
- **Who uses it:** you in the browser and both Hermes assistants through `ha_*` tools.
- **What it relies on:** its SQLite database and the devices on the home network.

## Photos (Immich)

Photos are high-volume personal data that the assistants cannot see.

- **What goes in:** photos and videos uploaded from phones running the Immich app, configured on each phone.
- **What comes out:** a browsable photo library with NVIDIA acceleration.
- **Who uses it:** you and your phones.
- **What it relies on:** the backup pool, where the photos themselves live, and the NVIDIA card.

## Dawarich

Dawarich records where you have been, and your Hermes can look it up.

- **What goes in:** location points sent by the tracking app on your phones.
- **What comes out:** location history. What Hermes looks up goes to the model it is using, which may be a cloud one.
- **Who uses it:** you, and your Hermes through the API with your own key. The key can change and delete entries.
- **What it relies on:** its Postgres database.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Neither Hermes reaches Immich. | You cannot ask Hermes for a photo. | Left for now; connect your Hermes with an Immich key limited to reading. |
