# Local Models

GPU-budgeted model routing and local classification on `nas`. See [AGENTS.md](AGENTS.md) for VRAM/model rules and [the Local models book page](../../../docs/src/local-models.md).

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/laya-nix](https://github.com/Cody-W-Tucker/laya-nix) | Vega-backed SystemOne classification service, feedback socket, and nightly training | [laya.nix](laya.nix) |
| [mostlygeek/llama-swap](https://github.com/mostlygeek/llama-swap) | OpenAI-compatible router managing model loading within the NAS GPU VRAM budget | [llama-swap.nix](llama-swap.nix) |

## Files here

| File | Purpose |
| --- | --- |
| [llama-swap.nix](llama-swap.nix) | `local-models` and `llama-swap` aspects, GGUF/ONNX model entries, and activity/eviction probes |
| [laya.nix](laya.nix) | `laya` classifier service, `laya-train` nightly refit timer, and `laya-feedback` CLI |
| [_endpoint.nix](_endpoint.nix) | Shared ports and host constants (`llama-swap`, `speech-history`, `laya`) |
| [llama-swap-models-answer.sh](llama-swap-models-answer.sh) | Probe script checking `llama-swap` response success rate |
| [llama-swap-models-stay-loaded.sh](llama-swap-models-stay-loaded.sh) | Probe script checking model eviction frequency in Loki |
