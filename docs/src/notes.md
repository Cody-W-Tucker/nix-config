# Notes

Your notes are Obsidian vaults on the NAS, edited from beast, and agents search them through QMD. Personal also syncs to your phone, while QMD connects the Markdown to agent search.

```mermaid
flowchart LR
  you(["You, at beast"])
  obs{{"Obsidian"}}
  notes["Notes on the NAS<br/>~/Knowledge"]
  help["Vault plugins<br/>linter, daily tasks, git backup"]
  qmd["QMD search"]
  hermes{{"Your Hermes"}}
  har{{"Any harness"}}
  phone(["Your phone"])
  g1["GAP: Base is not<br/>on your phone"]:::gap
  you -->|"write and organise notes"| obs
  help -->|"tidies notes and commits Personal locally"| obs
  obs -->|"saves over NFS to /mnt/knowledge"| notes
  notes -->|"read hourly by the index refresh"| qmd
  qmd -->|"searches notes"| hermes
  qmd -->|"searches notes"| har
  notes <-->|"Personal syncs both ways<br/>through Syncthing"| phone
  phone -.- g1
  g1 -.- notes
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Obsidian | Two vaults, `Personal` and `Base`, under `~/Knowledge` with the linter, daily-task rollover and local Git backup plugins. `Personal` also syncs to your phone. | [`modules/desktop/obsidian/`](../../modules/desktop/obsidian) |
| QMD search | Connects QMD to every harness and your Hermes; an hourly timer on the NAS runs QMD's update and embed against its externally configured index and collections. | [`modules/services/qmd.nix`](../../modules/services/qmd.nix) |

## Obsidian

Obsidian is set up for writing without housekeeping, except that deletion is immediate.

- **What goes in:** Markdown notes in `Personal` and `Base` under `~/Knowledge`, the NAS `/mnt/knowledge` over NFS.
- **What comes out:** notes tidied by the linter, except `Admin/`; daily notes under `Journal` with unfinished tasks rolled into the next day in `Personal`; local Git commits in `Personal` without pushing. Deletion is permanent and unconfirmed. `Personal` opens from the launcher and syncs both ways to your phone through Syncthing on the NAS.
- **What it relies on:** if the NFS mount fails, Obsidian cannot read or save notes; without the plugins, linting, rollover and backup stop. The phone sync waits for the Knowledge mount on the NAS before Syncthing starts.
- **What you can change:** plugins, hotkeys, snippets and daily-note settings; vault paths stay fixed.

## QMD search

QMD lets agents search your notes without opening Obsidian.

- **What goes in:** Markdown collections under `~/Knowledge` indexed by QMD. A user timer on the NAS refreshes that index hourly, running update then embed.
- **What comes out:** search over the index for every harness and your Hermes. The NAS runs QMD locally and beast reaches it over SSH; Hermes uses a QMD service on the NAS.
- **What it relies on:** if QMD or its service stops on the NAS, agents lose note search; if the hourly refresh stops, agents search an ageing index; SSH from beast must reach it.
- **What you can change:** which hosts get QMD in `qmd.nix`; the hourly refresh cadence there; collections and models in QMD's own config.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| `Base` is not on your phone. | `Base` notes are reachable only from beast and through agent search. | Add `Base` as a Syncthing folder to the phone, as `Personal` has. |
