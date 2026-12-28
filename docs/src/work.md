# Work

Paperless turns paper and dropped files into searchable documents, while Horae tracks time, Excalidraw sketches, Msgboard holds channels and threads, and Uptime Kuma watches customer websites. Both Hermes assistants reach Paperless; Cody's also reaches CRM. Your Hermes and the coding agents also reach Horae. Excalidraw and Msgboard stay in the browser.

```mermaid
flowchart LR
  you(["You"])
  scan["Scanner on beast"]
  pending[("Pending scans<br/>on beast")]
  consume["Consume folder<br/>on the NAS"]
  paperless["Paperless"]
  tika["Tika"]
  pgpt["Paperless-GPT"]
  assistants{{"Hermes assistants<br/>Cody and Jordan"}}
  cody{{"Cody's Hermes"}}
  coders{{"Coding agents<br/>on both machines"}}
  crm["CRM"]
  horae["Horae"]
  excal["Excalidraw"]
  uptime["Uptime Kuma"]
  sites["Customer websites"]
  msgboard["Msgboard"]

  you -->|"presses the scan button on beast"| scan
  scan -->|"crops and combines pages into one PDF"| pending
  pending -->|"a timer sends it over NFS every minute and waits while the NAS is down"| consume
  you -->|"copies files into a subfolder over NFS"| consume
  consume -->|"Paperless polls it every second; subfolders become tags"| paperless
  paperless -->|"sends office files and email for text extraction"| tika
  you -->|"searches, tags and edits"| paperless
  you -->|"reviews OCR and title suggestions"| pgpt
  pgpt -->|"reads documents and saves only when you approve"| paperless
  assistants -->|"search and read through the paperless MCP server"| paperless
  cody -->|"reads and updates contacts and deals"| crm
  you -->|"logs time in Horae"| horae
  you -->|"sketches in Excalidraw"| excal
  you -->|"checks customer sites in Uptime Kuma"| uptime
  uptime -->|"probes on schedule"| sites
  you -->|"posts in channels and threads"| msgboard
  cody -->|"reads and logs hours when asked, and suggests timers"| horae
  coders -->|"read and log hours when asked, and suggest timers"| horae
  uptime -->|"messages Discord when a site goes down"| you
  g1["GAP: no agent is connected<br/>to the board"]:::gap
  assistants -.- g1
  g1 -.- msgboard
  g2["GAP: nothing starts an agent<br/>when a site goes down"]:::gap
  uptime -.- g2
  g2 -.- assistants
  g3["GAP: Paperless-GPT suggestions<br/>wait for your approval"]:::gap
  pgpt -.- g3
  g3 -.- paperless
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Paperless | Document store at paperless.homehub.tv; scans and dropped files are consumed on the NAS. | [`modules/services/paperless.nix`](../../modules/services/paperless.nix) |
| Scanner on beast | Button scan on the iX500: crops pages into one PDF, queues it on beast and delivers it to the NAS each minute. | [`modules/services/paperless.nix`](../../modules/services/paperless.nix) |
| Paperless-GPT | Suggests OCR text and titles from local models at paperless-gpt.homehub.tv, saving only after you approve. | [`modules/services/paperless-gpt.nix`](../../modules/services/paperless-gpt.nix) |
| Tika | Extracts text from Office files and email for Paperless. | [`modules/services/tika.nix`](../../modules/services/tika.nix) |
| Horae | Time and project tracking at time.homehub.tv; your Hermes and the coding agents read and log hours through its API. | [`modules/services/horae.nix`](../../modules/services/horae.nix) |
| Excalidraw | Browser whiteboard at draw.homehub.tv; keeps no drawings on the NAS. | [`modules/services/excalidraw.nix`](../../modules/services/excalidraw.nix) |
| Uptime Kuma | Customer website uptime checks at uptime.homehub.tv; monitors and the Discord alert live in its UI. Its Homepage card sits last in Work. | [`modules/services/uptime-kuma.nix`](../../modules/services/uptime-kuma.nix) |
| CRM | Headless contacts, deals and pipeline for Cody's Hermes and Cody on beast; Jordan's Hermes does not get it. | [`packages/crm-cli/package.nix`](../../packages/crm-cli/package.nix) |
| Msgboard | Message board at board.homehub.tv for channels, threads and tasks; signs in with its own tokens, not single sign-on. | [`modules/services/msgboard.nix`](../../modules/services/msgboard.nix) |

## Paperless

Scans and dropped files become searchable documents.

- **What goes in:** the iX500 button on beast scans both sides into one PDF and queues it; NFS files in subfolders also enter. A timer sends queued scans to the NAS and holds them while unreachable.
- **What comes out:** searchable, editable documents at paperless.homehub.tv. Each NFS subfolder name becomes a tag; scans land outside any subfolder, so their tags follow Paperless's own rules.
- **Who uses it:** both Hermes assistants search and read through the `paperless` MCP server; Paperless-GPT uses the Paperless API; you tag.
- **What it relies on:** the NAS for queued scans and Tika for Office and email text.

## Paperless-GPT

Paperless-GPT improves poor scans without changing anything until you approve.

- **What goes in:** documents from Paperless.
- **What comes out:** local OCR text and title suggestions; auto-tagging and document-type suggestions are off.
- **Who uses it:** only you, at paperless-gpt.homehub.tv.
- **What it relies on:** the local models on the NAS, and the Paperless API.

## Horae

Horae is the only time store, and your agents can work in it for you.

- **What comes out:** a timer suggestion when you start client work with an agent; it starts only if you say yes. Ask, and an agent logs, corrects or totals hours.
- **Who uses it:** you at time.homehub.tv, your Hermes, and coding agents on both machines, each with its own token acting as you. Jordan's Hermes gets none. Reviewers and overnight runs get no coding-agents token; NAS problem-fixing sessions do, through your shared OpenCode server. Agents cannot create projects or clients, or change submitted entries.
- **What it relies on:** its Postgres database.

## Excalidraw

Excalidraw is a stateless whiteboard: the container holds no drawings.

- **Who uses it:** only you, at draw.homehub.tv; clearing browser storage loses a sketch.

## Uptime Kuma

Uptime Kuma messages you on Discord when a customer site goes down.

- **What comes out:** uptime history at uptime.homehub.tv; monitors and the Discord alert live in its UI.
- **Who uses it:** only you, from its Homepage card last in Work.
- **What it relies on:** the NAS and the home internet; while either is down, an outage goes unreported.

## Msgboard

Msgboard holds channels, threads and tasks at board.homehub.tv.

- **Who uses it:** only you in the browser for now; no agent is connected yet.
- **What it relies on:** its database and uploads on the NAS, which the nightly backup copies.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| No agent is connected to Msgboard. | Agents working together have no shared place for state, though the board was added for people and agents. | Issue a board token to each agent that should post. |
| Nothing starts an agent when a customer website goes down. | Uptime Kuma messages Discord only, so fixing the site still waits for you to pick it up. | Start your Hermes from the Uptime Kuma Discord alert. |
| Paperless-GPT suggestions need your approval for each document. | Better scan text and titles stay unsaved until you approve each one. | Let Paperless-GPT save suggestions without approval, for chosen documents. |
