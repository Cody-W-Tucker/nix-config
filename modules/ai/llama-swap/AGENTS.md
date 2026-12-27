# llama-swap

Local model serving on the NAS, the only host that runs shared models. Write it as NAS configuration: set llama-swap's own `settings` directly with plain `let` bindings, not new options.

| File | Owns |
| --- | --- |
| `llama-swap.nix` | The llama-swap aspect (`local-ai`): service, llama-server command rendering, routing sets, systemd, firewall, Homepage card |
| `_models.nix` | GGUF models: download pin and llama-server flags per model |
| `audio.nix` | The `agent-voice` aspect (`agents`): speech models on helper servers, the speech-history service, its firewall port and backup |
| `laya.nix` | The `laya` aspect: Laya gateway, Vega worker, training timer, label backup, and the `services.laya` options Karakeep triage reads |
| `classifiers.nix` | Laya classifier definitions |
| `_endpoint.nix` | Host and ports, also read by beast's clients |

- Select models explicitly; no hidden mutable defaults.
- Chat clients, editors and Hermes integrate from their own aspects, unless they exist only as clients of this endpoint.
- A multimodal model must set `mmprojFile` to its matching projector, or llama-server rejects image input.
- Tuning benchmarks are in past sessions and notes saved with deja `remember`; search them with deja recall, naming this file.
- Learned speech-history rules live on the NAS until declared. When the user asks to keep them, run `curl -sf http://nas:8092/vocabulary | jq . > modules/ai/llama-swap/_speech-vocabulary.json` and commit it. A declared rule returns after `DELETE /vocabulary`; remove it from that file instead.
