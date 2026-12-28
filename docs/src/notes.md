# Notes

Your notes are Obsidian vaults on the NAS, edited from beast, and agents search them through QMD. The vaults handle writing and tidy-up, while QMD connects the Markdown to agent search.

```mermaid
flowchart LR
  you(["You, at beast"])
  obs{{"Obsidian"}}
  notes["Notes on the NAS<br/>~/Knowledge"]
  help["Vault plugins<br/>linter, daily tasks, git backup"]
  qmd["QMD search"]
  hermes{{"Your Hermes"}}
  har{{"Any harness"}}
  g1["GAP: new notes stay out of search until a manual reindex"]:::gap
  you -->|"write and organise notes"| obs
  help -->|"tidies notes and commits Personal locally"| obs
  obs -->|"saves over NFS to /mnt/knowledge"| notes
  notes -->|"read by the index"| qmd
  qmd -->|"searches notes"| hermes
  qmd -->|"searches notes"| har
  notes -.- g1
  g1 -.- qmd
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Obsidian | Two vaults, `Personal` and `Base`, under `~/Knowledge` with the linter, daily-task rollover and local Git backup plugins. | [`modules/apps/obsidian/`](../../modules/apps/obsidian) |
| QMD search | Connects QMD to every harness and your Hermes; QMD's index and collections are configured outside this repository. | [`modules/context/qmd.nix`](../../modules/context/qmd.nix) |

## Obsidian

Obsidian is set up for writing without housekeeping, except that deletion is immediate.

- **What goes in:** Markdown notes in `Personal` and `Base` under `~/Knowledge`, the NAS `/mnt/knowledge` over NFS.
- **What comes out:** notes tidied by the linter, except `Admin/`; daily notes under `Journal` with unfinished tasks rolled into the next day in `Personal`; local Git commits in `Personal` without pushing. Deletion is permanent and unconfirmed. `Personal` opens from the launcher.
- **What it relies on:** if the NFS mount fails, Obsidian cannot read or save notes; without the plugins, linting, rollover and backup stop.
- **What you can change:** plugins, hotkeys, snippets and daily-note settings; vault paths stay fixed.

## QMD search

QMD lets agents search your notes without opening Obsidian.

- **What goes in:** Markdown collections under `~/Knowledge` indexed by QMD.
- **What comes out:** search over the index for every harness and your Hermes. The NAS runs QMD locally and beast reaches it over SSH; Hermes uses a QMD service on the NAS. The other Hermes instance does not get notes.
- **What it relies on:** if QMD or its service stops on the NAS, agents lose note search; SSH from beast must reach it.
- **What you can change:** which hosts get QMD in `qmd.nix`; collections and models in QMD's own config.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Nothing refreshes the QMD index after a note changes; the last refresh was 81 days before 28 December 2026, and at least 28 notes changed since. | Agents get no warning and search the old snapshot, so recent notes are missing. | Add a systemd timer on the NAS running `qmd update` and `qmd embed`. |

`qmd.nix` starts the Hermes server and registers clients, but nothing in this repository runs QMD maintenance. A timer using QMD's own `qmd update` and `qmd embed` closes the gap.
