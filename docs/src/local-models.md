# Local models

One GPU on the NAS runs the small models for documents, memory, search, voice and classification. Those models take turns in a shared GPU budget; the embedding model runs on the GPU beside the 9B model, using 1050 MB of the 7500 MB budget. No shared model service runs on beast — Hex's dictation model, on [Speak](voice.md), is the exception, running locally there.

```mermaid
flowchart LR
  docs["Paperless-GPT"]
  hindsight["Hindsight"]
  karakeep["Karakeep"]
  search["Hister, Miniflux curator, deja"]
  hermes["Hermes"]
  classifiers["Karakeep triage,<br/>Langfuse mode radar"]
  laya["Laya"]
  q9["qwen-3.5-9b"]
  q4["qwen-3.5-4b"]
  emb["qwen3-embedding-0.6b"]
  rr["bge-reranker-v2-m3"]
  ocr["glm-ocr-f16"]
  stt["fluid-speech-pro-clean"]
  vega["vega"]
  swap["llama-swap on the NAS<br/>loads and evicts GPU models"]
  loki["Loki on the NAS<br/>llama-swap logs"]
  cody["Cody"]

  docs -->|"writes titles and text"| q9
  docs -->|"reads page scans"| ocr
  hindsight -->|"retains and consolidates memories"| q9
  hindsight -->|"embeds memories"| emb
  hindsight -->|"reranks recall"| rr
  karakeep -->|"summarises links and images"| q4
  karakeep -->|"embeds saved pages"| emb
  search -->|"embeds pages, articles and sessions"| emb
  hermes -->|"titles chats and profile summaries"| q4
  hermes -->|"transcribes voice"| stt
  classifiers -->|"classifies bookmarks and turns"| laya
  laya -->|"runs its worker"| vega
  swap -->|"capacity logs forwarded to"| loki
  loki -->|"alerts Cody only, no agent,<br/>when evictions pass five in an hour"| cody
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Model service | One endpoint on the NAS serves every local model, loading one on request and evicting idle GPU models when the card is full. The embedding model runs on the GPU at 1050 MB beside the 9B model, protected by the highest eviction cost. Probes check success every five minutes and count evictions in Loki, alerting you only past five in an hour. | [llama-swap.nix](../../modules/ai/models/llama-swap.nix) |
| Classifiers | Laya answers classification questions with Vega and falls back to a cloud teacher when unsure; corrections become training labels. | [laya.nix](../../modules/ai/models/laya.nix) |
| GPU | Both hosts run NVIDIA's driver; the NAS caps its card's power and clock and publishes GPU metrics. | [nvidia.nix](../../modules/system/nvidia.nix) |

## What each model does

| Model | Job | Who depends on it |
| --- | --- | --- |
| qwen-3.5-9b | Writes document titles and text; retains and consolidates memories. | Paperless-GPT, Hindsight |
| qwen-3.5-4b | Summarises and describes saved links; titles chats and profile summaries. | Karakeep, both Hermes instances |
| qwen3-embedding-0.6b | Embeds saved pages, feed entries, memories, bookmarks and sessions, on the GPU beside the 9B model so it stays loaded and answers fast. | Hindsight, Karakeep, Hister, Miniflux curator, deja |
| bge-reranker-v2-m3 | Reranks Hindsight recall candidates. | Hindsight |
| glm-ocr-f16 | Reads page images for Paperless-GPT. | Paperless-GPT |
| fluid-speech-pro-clean | Transcribes voice notes and requests from the tailnet. | Hermes |
| vega | Runs Laya's classifier answers on the GPU. | Karakeep triage, Langfuse mode radar |

## Model service

The local models share one GPU, so asking for one can unload another and make the next request wait. The embedding model runs on the GPU beside the 9B model within the 7500 MB budget, protected by the highest eviction cost, so a 9B request evicts the reranker before it. The 9B model serves one request at a time, so a second waits, and a request beyond its context is refused. The budget leaves headroom for GPU work the router cannot see, such as QMD search and Immich photo processing, which can still exceed that headroom.

- **What goes in:** requests from the services in the map, plus embeddings from beast's deja client over the tailnet.
- **What is watched:** each model's answered-request share over two hours, from the worst-answering model. Cancelled or wrong requests do not count; none counted means no failure. Below 98% for ten minutes sends the problem to [Health](monitoring.md). Evictions in Loki are counted per model: past five in an hour for ten minutes alerts you only, starting no agent; unreachable Loki fails the probe, not zero.
- **What stops when it is down:** Paperless-GPT cannot title or read scans, Karakeep stops summarising and embedding, and Hindsight cannot retain or recall memories. Feed curation loses its bookmark comparison, history and session search loses matching by meaning, Hermes loses transcription and chat titles, and Laya loses Vega.
- **What you can change:** which models exist and when idle ones unload, beside each declaration; where the embedding model runs is likewise set beside its declaration. The 9B model therefore takes turns with transcription rather than running alongside it, but runs beside embeddings.

## Laya

Laya gives the classifiers a local answer and asks a cloud teacher only when Vega is unsure.

- **What goes in:** saved bookmarks from Karakeep triage and recent turns from the Langfuse mode radar.
- **What comes out:** a filed service or CodyOS candidate for bookmarks, and a mode label for turns.
- **What it relies on:** Vega on the GPU; corrections from you and confident teacher answers become training labels for the next refit.
- **What you can change:** classifier questions and criteria live beside Karakeep and the mode radar; learning settings live in Laya.

## GPU

Both hosts run NVIDIA's driver, but only the NAS's card serves these shared models.

- **What you can change:** the power cap and clock are host settings in [nas.nix](../../modules/hosts/nas.nix); the driver and GPU metrics are in `nvidia.nix`.
