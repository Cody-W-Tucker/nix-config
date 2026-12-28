# Local models

One GPU on the NAS runs small models for documents, memory, search, voice and classification. Models take turns in a shared GPU budget, and no shared model service runs on beast — Hex's dictation model, on [Speak](speak.md), is the exception, running locally there.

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
  tts["kokoro-82m"]
  vega["vega"]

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
  hermes -->|"speaks replies"| tts
  classifiers -->|"classifies bookmarks and turns"| laya
  laya -->|"runs its worker"| vega
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Model service | One OpenAI-compatible endpoint on the NAS serves every local model, loading one when requested and evicting idle ones when the GPU is full. Consumers declare the model they need. | [llama-swap.nix](../../modules/ai/models/llama-swap.nix) |
| Classifiers | Laya answers classification questions with Vega and falls back to a cloud teacher when unsure; corrections become training labels. | [laya.nix](../../modules/ai/models/laya.nix) |
| GPU | Both hosts run NVIDIA's driver; the NAS caps its card's power and clock and publishes GPU metrics. | [nvidia.nix](../../modules/system/nvidia.nix) |

## What each model does

| Model | Job | Who depends on it |
| --- | --- | --- |
| qwen-3.5-9b | Writes document titles and text; retains and consolidates memories. | Paperless-GPT, Hindsight |
| qwen-3.5-4b | Summarises and describes saved links; titles chats and profile summaries. | Karakeep, both Hermes instances |
| qwen3-embedding-0.6b | Embeds saved pages, feed entries, memories, bookmarks and sessions. | Hindsight, Karakeep, Hister, Miniflux curator, deja |
| bge-reranker-v2-m3 | Reranks Hindsight recall candidates. | Hindsight |
| glm-ocr-f16 | Reads page images for Paperless-GPT. | Paperless-GPT |
| fluid-speech-pro-clean | Transcribes voice notes and requests from the tailnet. | Hermes |
| kokoro-82m | Speaks replies and requests from the tailnet. | Hermes |
| vega | Runs Laya's classifier answers on the GPU. | Karakeep triage, Langfuse mode radar |
| inkling-2-mini | Served; no file in this repository selects it, though Hermes may pick it in its own settings. | No declared consumer |

## Model service

All local models share one GPU, so asking for one can unload another and make the next request wait.

- **What goes in:** requests from the services in the map, plus embeddings from beast's deja client over the tailnet.
- **What stops when it is down:** Paperless-GPT cannot title or read scans, Karakeep stops summarising and embedding, and Hindsight cannot retain or recall memories. Feed curation loses its bookmark comparison, history and session search loses matching by meaning, Hermes loses speech and chat titles, and Laya loses Vega.
- **What you can change:** which models exist and when idle ones unload, beside each declaration.

## Laya

Laya gives the classifiers a local answer and asks a cloud teacher only when Vega is unsure.

- **What goes in:** saved bookmarks from Karakeep triage and recent turns from the Langfuse mode radar.
- **What comes out:** a filed service or CodyOS candidate for bookmarks, and a mode label for turns.
- **What it relies on:** Vega on the GPU; corrections from you and confident teacher answers become training labels for the next refit.
- **What you can change:** classifier questions and criteria live beside Karakeep and the mode radar; learning settings live in Laya.

## GPU

Both hosts run NVIDIA's driver, but only the NAS's card serves these shared models.

- **What you can change:** the power cap and clock are host settings in [nas.nix](../../modules/hosts/nas.nix); the driver and GPU metrics are in `nvidia.nix`.
