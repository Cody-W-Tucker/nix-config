# Agents

Your Hermes and Jordan's Hermes are two assistants on the NAS built from the same package. Yours works across your notes, work and accounts; Jordan's helps her run the household and her own work.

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
  interview["Interview service<br/>on the NAS"]
  ledger[("Persona ledger<br/>shared with coding sessions")]
  repair["Pi repair sessions<br/>on the NAS<br/>(see Health)"]
  gap2["GAP: no regular brief<br/>of feeds and the world"]:::gap
  gap3["GAP: assistants do not<br/>speak replies"]:::gap

  you -->|"messages from the desktop app, Discord or web page"| yours
  jordan -->|"messages from the web page"| jordans
  yours <-->|"message each other"| jordans
  yours -->|"recalls and retains in the cody bank"| memory
  jordans -->|"recalls and retains in the jordan bank"| memory
  memory -->|"save failures below target go to"| repair
  yours -->|"handles lights, meals, budget, documents and web"| household
  jordans -->|"handles lights, meals, budget, documents and web"| household
  yours -->|"searches them"| mine
  yours -->|"drafts mail, checks clients and sends coding work"| work
  yours -->|"transcribes voice and titles chats"| local
  jordans -->|"transcribes voice and titles chats"| local
  yours -->|"searches pages you visited"| hister
  yours -->|"asks interview questions through<br/>a socket only it can open"| interview
  interview -->|"runs as you and saves answers<br/>to the persona ledger"| ledger
  ledger -->|"coding sessions build the persona from it"| work
  yours -.- gap2
  gap2 -.- mine
  local -.- gap3
  gap3 -.- yours
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Your Hermes | Your assistant runs on the NAS and answers from the desktop app, Discord or its web page. It can act in your accounts, notes, feeds and coding work. Scheduled jobs do not get risky commands auto-approved, because they read untrusted mail and pages. | [modules/ai/hermes](../../modules/ai/hermes) |
| Interviews | Your Hermes asks you persona and cross-project questions on the NAS; a socket service runs as you and saves answers to the same persona ledger coding sessions use. | [interview.nix](../../modules/ai/interview.nix) |
| Jordan's Hermes | Jordan's assistant for the house, meals, budget, documents and her own work, with its own login, chats, files and memory bank. | [hermes-jordan.nix](../../modules/ai/hermes/jordan/hermes-jordan.nix), [second-gateway.nix](../../modules/ai/hermes/jordan/second-gateway.nix) |
| Memory (Hindsight) | One NAS memory service holds a separate bank for each assistant; both retain and recall automatically. Save success over the last day is checked against a target, so failed saves reach a repair agent. | [hindsight.nix](../../modules/ai/hindsight.nix) |
| Agent voice | Both assistants hear voice notes through the same NAS speech model, with their own transcript history and vocabulary. | [agent-voice.nix](../../modules/ai/voice/agent-voice.nix) |
| Web extraction | Firecrawl runs on the NAS and falls back to its cloud service; both assistants and coding agents use it. | [firecrawl.nix](../../modules/services/firecrawl.nix) |

| Thing | What Hermes does with it | Which Hermes |
| --- | --- | --- |
| Home Assistant | Lights, climate and sensors | Both |
| Mealie | Recipes and meal plans | Both |
| Actual | Budget; asks before changing | Both |
| Paperless | Searches documents | Both |
| The web | Extracts pages with Firecrawl | Both |
| Local models and speech | Titles, profiles and transcription | Both |
| Notes | Searches your notes | Yours |
| Bookmarks | Searches Karakeep | Yours |
| Browsing history | Searches pages you visited | Yours |
| Feeds | Reads unread articles | Yours |
| Past sessions | Searches read-only | Yours |
| Google Workspace | Gmail, Calendar, Drive, Docs and Sheets | Yours |
| Clients | Contacts and commitments | Yours |
| Location history | Looks up and corrects places and visits in Dawarich | Yours |
| Coding work | OpenCode, GitHub and the read-only CodyOS checkout | Yours |
| Interviews | Asks persona and project questions and saves your answers | Yours |
| Memory | Recalls and keeps preferences, in a bank for each person | Both |
| Traces | Records its runs in Langfuse | Yours |

## Your Hermes

Your assistant works across your accounts, notes and coding projects.

- **Who uses it:** your scheduled jobs, running without you present. When one needs a risky command, that command is refused and the job carries on without it.
- **What you can change:** its model is owned by Hermes itself, so Nix leaves it alone and your changes survive updates; Nix ships skill packs read-only, and Hermes owns their on/off state.

## Interviews

Your Hermes can interview you in chat, so answers land in the same persona your coding sessions build from.

- **What goes in:** your answers to queued persona questions and questions about goals that span projects.
- **What comes out:** answers saved to the persona ledger, alongside what coding sessions record.
- **Who uses it:** your Hermes on the NAS, through the interview skills it is given. Operations that draft, test or publish the persona stay in coding sessions. OpenCode gets a project interview of its own; see [Harnesses](coding-agents.md).
- **What it relies on:** the service runs as you from the prompts repository, where interview cases are scoped, and writes to your local persona ledger.

## Jordan's Hermes

Jordan talks to her assistant to help run the household and her own work.

- **What goes in:** her messages and voice notes, and the shared recipes, budget, documents and home devices.
- **What comes out:** answers, meal plans, budget changes she has agreed to, and control of the house.
- **Who uses it:** Jordan, with her own login and chats. It remembers her preferences in the `jordan` bank.

## Memory (Hindsight)

One memory service gives each assistant a bank of its own, so each learns its own person.

- **What goes in:** conversation turns both assistants keep automatically, plus consolidation by the NAS model service.
- **What comes out:** relevant memories recalled during chat, browsable for both banks at `memory.homehub.tv`. Also a save-success percentage across both banks over the last 24 hours, where saves stuck pending or processing for over an hour count as not worked; no saves counts as no activity.
- **Who uses it:** both assistants and you browsing; also a repair agent when that percentage stays below target for 30 minutes, which may retry saves that failed from a fixed cause and never deletes memories or operations.
- **What it relies on:** the NAS model service for memory writes, embeddings and reranking; when it is down, memory writes and recall degrade, and failing saves now reach a repair agent instead of passing silently.

## Agent voice

The assistants hear voice notes through the shared NAS speech service; their vocabulary and transcript history are separate from Hex dictation (see [Speak](voice.md)).

- **What goes in:** voice notes for both assistants, plus corrections made to transcripts.
- **What comes out:** corrected transcripts; raw audio is temporary, while transcripts stay in backups.
- **What it relies on:** the NAS speech model and transcript history service; without the history service, transcription still works without custom fixes.
- **What you can change:** declared fixes in `_speech-vocabulary.json`; learned corrections stay on the NAS until added there.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| No regular Hermes brief of your feeds and the world | You check feeds and wider news yourself, with no scheduled summary from Hermes. | Schedule the brief as a Hermes job; it is not Nix code. |
| Assistants do not speak replies. | Voice notes get text replies only. | Serve a replacement text-to-speech model from the NAS model service and point Hermes at it. |
