# Agents

Your Hermes and Jordan's Hermes are two assistants on the NAS built from the same package. Yours reaches your notes, work and accounts; Jordan's reaches the shared household services and has its own chats, files and memory bank.

```mermaid
flowchart LR
  you(["You"])
  jordan(["Jordan"])
  yours{{"Your Hermes"}}
  jordans{{"Jordan's Hermes"}}
  memory[("Hindsight memory<br/>cody and jordan banks")]
  household["Shared household<br/>Home Assistant, Mealie,<br/>Actual, Paperless, Firecrawl"]
  mine["Your notes, bookmarks,<br/>feeds and past sessions"]
  work["Your Google Workspace,<br/>clients and coding work"]
  local["NAS speech<br/>and small models"]
  hister["Browsing history<br/>(Hister)"]
  gap["GAP: your Hermes cannot<br/>search browsing history"]:::gap
  gap2["GAP: no regular brief<br/>of feeds and the world"]:::gap

  you -->|"messages from the desktop app, Discord or web page"| yours
  jordan -->|"messages from the web page"| jordans
  yours <-->|"message each other"| jordans
  yours -->|"recalls and retains in the cody bank"| memory
  jordans -->|"recalls and retains in the jordan bank"| memory
  yours -->|"handles lights, meals, budget, documents and web"| household
  jordans -->|"handles lights, meals, budget, documents and web"| household
  yours -->|"searches them"| mine
  yours -->|"drafts mail, checks clients and sends coding work"| work
  yours -->|"speaks and titles chats"| local
  jordans -->|"speaks and titles chats"| local
  yours -.- gap
  gap -.- hister
  yours -.- gap2
  gap2 -.- mine
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Your Hermes | Your assistant runs on the NAS and answers from the desktop app, Discord or its web page. It can act in your accounts, notes, feeds and coding work. | [modules/ai/hermes](../../modules/ai/hermes) |
| Jordan's Hermes | A second assistant with its own login, chats, files and memory bank. It reaches only the shared household services. | [hermes-jordan.nix](../../modules/ai/hermes/hermes-jordan.nix) |
| Memory (Hindsight) | One NAS memory service holds a separate bank for each assistant; both retain and recall automatically. | [hindsight.nix](../../modules/ai/hindsight.nix) |
| Agent voice | Both assistants hear and speak through the same NAS speech models, with their own transcript history and vocabulary. | [voice.nix](../../modules/ai/voice/voice.nix) |
| Web extraction | Firecrawl runs on the NAS and falls back to its cloud service; both assistants and coding agents use it. | [firecrawl.nix](../../modules/services/firecrawl.nix) |

| Thing | Your Hermes | Jordan's Hermes |
| --- | --- | --- |
| Home Assistant | Lights, climate and sensors | Same |
| Mealie | Recipes and meal plans | Same |
| Actual | Budget; asks before changing | Same |
| Paperless | Searches documents | Same |
| The web | Extracts pages with Firecrawl | Same |
| Local models and speech | Titles, profiles and voice | Same |
| Notes | Searches your notes | No access |
| Bookmarks | Searches Karakeep | No access |
| Feeds | Reads unread articles | No access |
| Past sessions | Searches read-only | No access |
| Google Workspace | Gmail, Calendar, Drive, Docs and Sheets | No access |
| Clients | Contacts and commitments | No access |
| Location history | Looks up and corrects places and visits in Dawarich | No access |
| Coding work | OpenCode, GitHub and the read-only CodyOS checkout | No access |
| Memory | `cody` bank | `jordan` bank |
| Traces | Traced in Langfuse | Not traced |

## Your Hermes

Your assistant is the one with access to your accounts and notes.

- **What you can change:** its model and skills are owned by Hermes itself, so Nix leaves them alone and your changes survive updates.

## Jordan's Hermes

Jordan's assistant is deliberately kept to the shared household services and cannot see your notes, bookmarks, feeds, past sessions or work. It has its own chats, files and memory bank, and its runs are not traced in Langfuse.

## Memory (Hindsight)

The two assistants share one memory service but keep separate banks, so what each remembers does not mix.

- **What goes in:** conversation turns both assistants keep automatically, plus consolidation by the NAS model service.
- **What comes out:** relevant memories recalled during chat, browsable for both banks at `memory.homehub.tv`.
- **What it relies on:** the NAS model service for memory writes, embeddings and reranking; when it is down, memory writes and recall degrade.

## Agent voice

The assistants hear and speak through the shared NAS speech service; their vocabulary and transcript history are separate from Hex dictation (see [Speak](speak.md)).

- **What goes in:** voice notes and speech for both assistants, plus corrections made to transcripts.
- **What comes out:** corrected transcripts and spoken replies; raw audio is temporary, while transcripts stay in backups.
- **What it relies on:** the NAS speech models and transcript history service; without the history service, speech still works without custom fixes.
- **What you can change:** declared fixes in `_speech-vocabulary.json`; learned corrections stay on the NAS until added there.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Hermes cannot search your browsing history | You can ask coding agents about pages you read, but Hermes has no Hister tool, so you must retell the page yourself. | Add Hister's MCP endpoint and token to your Hermes MCP servers, as QMD and deja already are; `hister.nix` wires only the harness client. |
| No regular Hermes brief of your feeds and the world | You check feeds and wider news yourself, with no scheduled summary from Hermes. | Schedule the brief as a Hermes job; it is not Nix code. |
