# AI

Coding harnesses, personal assistants, tracing, local inference, shared memory, and speech.

## External integrations

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/Cognitive-Assistant](https://github.com/Cody-W-Tucker/Cognitive-Assistant) | Coding-agent skills, experiments, Langfuse OTEL wiring, and `interview` plugin | [coding-agents/](coding-agents/README.md), [langfuse/](langfuse/README.md), [interview.nix](interview.nix) |
| [Cody-W-Tucker/prompts](https://github.com/Cody-W-Tucker/prompts) | Shared harness prompts, interactive context, and Hermes persona | [coding-agents/](coding-agents/README.md), [hermes/](hermes/README.md) |
| [Cody-W-Tucker/kiwari](https://github.com/Cody-W-Tucker/kiwari) | Harness rules, turn checks, and post-edit lint/nib warnings | [coding-agents/kiwari.nix](coding-agents/kiwari.nix) |
| [Cody-W-Tucker/laya-nix](https://github.com/Cody-W-Tucker/laya-nix) | Vega-backed local classification and after-hours training | [models/laya.nix](models/laya.nix) |
| [NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent) | Personal assistant gateways on `nas` and desktop client on `beast` | [hermes/](hermes/README.md) |
| [langfuse/langfuse](https://github.com/langfuse/langfuse) | Self-hosted LLM trace storage and scoring UI | [langfuse/](langfuse/README.md) |
| [numtide/llm-agents.nix](https://github.com/numtide/llm-agents.nix) | Agent CLIs, `no-mistakes`, `deja-vu`, and `hindsight` packages | [coding-agents/](coding-agents/README.md), [hindsight.nix](hindsight.nix) |

## Contents

| Path | Role | Book |
| --- | --- | --- |
| [coding-agents/](coding-agents/README.md) | Five coding harnesses, skills, MCP servers, `deja`, `board`, `inbox`, `no-mistakes` | [coding-agents.md](../../docs/src/coding-agents.md) |
| [hermes/](hermes/README.md) | Cody's and Jordan's Hermes assistants, plugins, Google Workspace, desktop app | [personal-assistants.md](../../docs/src/personal-assistants.md) |
| [langfuse/](langfuse/README.md) | Langfuse server, harness OTEL/plugin export, backups, metrics, alerts | [coding-agents.md](../../docs/src/coding-agents.md), [monitoring.md](../../docs/src/monitoring.md) |
| [models/](models/README.md) | `llama-swap` VRAM router and `laya` local classifier | [local-models.md](../../docs/src/local-models.md) |
| [voice/](voice/README.md) | NAS Sherpa ONNX speech server and speech-history correction service | [voice.md](../../docs/src/voice.md) |
| [hindsight.nix](hindsight.nix) | Long-term Hermes memory bank and save probe ([hindsight-memories-save.sh](hindsight-memories-save.sh)) | [personal-assistants.md](../../docs/src/personal-assistants.md) |
| [interview.nix](interview.nix) | OpenCode project-interview MCP server and skills (plus Hermes skill wiring) | [coding-agents.md](../../docs/src/coding-agents.md) |
