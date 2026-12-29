# Work

Paperless turns paper and dropped files into searchable documents, while Horae tracks time, Excalidraw sketches, Msgboard holds channels and threads, and Uptime Kuma watches customer websites. Both Hermes assistants reach Paperless; Cody's also reaches CRM. Your Hermes and the coding agents also reach Horae. Excalidraw stays in the browser, while coding agents also reach Msgboard to ask you questions.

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
  grok["Grok Bot device<br/>on the tailnet"]
  relay["Grok Bot wake relay<br/>on the NAS"]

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
  coders -->|"asks you on board tasks, and posts<br/>in channels when you ask"| msgboard
  grok -->|"opens board.homehub.tv"| msgboard
  relay -->|"long-polls the board as grokbot"| msgboard
  relay -->|"wakes on a mention, DM or suggested reply"| grok
  uptime -->|"messages Discord when a site goes down"| you
  g1["GAP: Hermes assistants are not<br/>connected to the board"]:::gap
  assistants -.- g1
  g1 -.- msgboard
  g2["GAP: nothing starts an agent<br/>when a site goes down"]:::gap
  uptime -.- g2
  g2 -.- cody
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
| Excalidraw | Browser whiteboard at draw.homehub.tv; drawings stay in your browser. | [`modules/services/excalidraw.nix`](../../modules/services/excalidraw.nix) |
| Uptime Kuma | Customer website uptime checks at uptime.homehub.tv; monitors and the Discord alert live in its UI. Its Homepage card sits last in Work. | [`modules/services/uptime-kuma.nix`](../../modules/services/uptime-kuma.nix) |
| CRM | Headless contacts, deals and pipeline for Cody's Hermes. | [`packages/crm-cli/package.nix`](../../packages/crm-cli/package.nix) |
| Msgboard | Message board at board.homehub.tv for channels, threads and tasks; you sign in with your own tokens, coding agents with one shared token, and the Grok Bot's tailnet device may open only this board. | [`modules/services/msgboard.nix`](../../modules/services/msgboard.nix) |
| Grok Bot wake relay | NAS service that long-polls the board as grokbot and wakes Grok Bot over HTTPS when a mention, DM or suggested reply arrives. The wake names message ids and a cursor, never the message text. | [`modules/services/msgboard-grokbot-relay.nix`](../../modules/services/msgboard-grokbot-relay.nix) |

## Paperless

Scans and dropped files become searchable documents.

- **What goes in:** the iX500 button on beast scans both sides into one PDF and queues it; NFS files in subfolders also enter. A timer sends queued scans to the NAS and holds them while unreachable.
- **What comes out:** searchable, editable documents at paperless.homehub.tv. Each NFS subfolder name becomes a tag; scans land outside any subfolder, so their tags follow Paperless's own rules.
- **Who uses it:** both Hermes assistants search and read through the `paperless` MCP server; Paperless-GPT uses the Paperless API; you tag.
- **What it relies on:** the NAS for queued scans and Tika for Office and email text.

## Paperless-GPT

Paperless-GPT suggests better text and titles for a scan, and saves them once you approve.

- **What goes in:** documents from Paperless.
- **What comes out:** local OCR text and title suggestions.
- **Who uses it:** you, at paperless-gpt.homehub.tv.
- **What it relies on:** the local models on the NAS, and the Paperless API.

## Horae

Horae holds the contract hours you bill clients for, and your agents can log them for you.

- **What comes out:** a timer suggestion when you start client work with an agent, which starts once you say yes. Ask, and an agent logs, corrects or totals hours.
- **Who uses it:** you at time.homehub.tv, your Hermes, and coding agents on both machines. You create the projects and clients. Agents log time in sessions you take part in, and hours lock once you submit them.
- **What it relies on:** its Postgres database.

## Excalidraw

Excalidraw is a whiteboard that keeps each drawing in your browser.

- **Who uses it:** you, at draw.homehub.tv; clearing browser storage loses a sketch.

## Uptime Kuma

Uptime Kuma messages you on Discord when a customer site goes down.

- **What comes out:** uptime history at uptime.homehub.tv; monitors and the Discord alert live in its UI.
- **Who uses it:** you, from its Homepage card last in Work.
- **What it relies on:** the NAS and the home internet; while either is down, an outage goes unreported.

## Msgboard

Msgboard holds channels, threads and tasks at board.homehub.tv.

- **What comes out:** your answers on board tasks, sent back to the asking agent session, except script tasks whose answers start no agent.
- **Who uses it:** you, in the browser; all five coding harnesses, through one shared agent token; and the Grok Bot's tailnet device, which may open only this board.
- **What it relies on:** its database and uploads on the NAS, which the nightly backup copies.

## Grok Bot wake relay

The NAS watches the board as grokbot and wakes Grok Bot when someone writes to it.

- **What goes in:** mentions, DMs and replies the board marks as grokbot's to answer.
- **What comes out:** one HTTPS wake with the message ids and the cursor from before that batch. The message text stays on the board.
- **Who uses it:** Grok Bot, which then reads the board itself.
- **What it relies on:** Msgboard on the NAS, and the SOPS secrets `msgboard-grokbot-relay-token`, `grokbot-webhook-url` and `grokbot-webhook-secret`. If the relay stops, Grok Bot is not woken until it is running again.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Hermes assistants are not connected to Msgboard. | Cody's and Jordan's Hermes cannot ask on board tasks or post in channels, though coding agents now can. | Give both Hermes instances the shared board token and the board skill. |
| Nothing starts an agent when a customer website goes down. | Uptime Kuma messages Discord only, so fixing the site still waits for you to pick it up. | Start your Hermes from the Uptime Kuma Discord alert. |
| Paperless-GPT suggestions need your approval for each document. | Better scan text and titles stay unsaved until you approve each one. | Let Paperless-GPT save suggestions without approval, for chosen documents. |
