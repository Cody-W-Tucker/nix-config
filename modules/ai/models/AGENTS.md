# llama-swap

Local model serving on the NAS, the only host that runs shared models. Consumer aspects declare the models they need through `codyos.localAi.models` with `vramMb` and `evictCost` so the capacity router manages VRAM automatically.

| File | Owns |
| --- | --- |
| `llama-swap.nix` | The llama-swap aspect (`local-models`): `codyos.localAi` options, service, llama-server command rendering, capacity router, systemd, firewall, Homepage card |
| `../voice/agent-voice.nix` | The `agent-voice` aspect (`voice.transcription`): the speech-history service, its firewall port and backup |
| `laya.nix` | The `laya` aspect: Laya gateway, Vega worker, training timer, and label backup, configured through the upstream `services.laya` options |
| `_endpoint.nix` | Host and ports, also read by beast's clients |

- Select models explicitly; no hidden mutable defaults.
- Consumers declare their own `services.laya.classifiers` in their owning aspects.
- Chat clients, editors and Hermes integrate from their own aspects, unless they exist only as clients of this endpoint.
- A multimodal model must set `mmprojFile` to its matching projector, or llama-server rejects image input.
- Tuning benchmarks are in past sessions and notes saved with deja `remember`; search them with deja recall, naming this file.
- Learned speech-history rules live on the NAS until declared. When the user asks to keep them, run `curl -sf http://nas:8092/vocabulary | jq . > modules/ai/voice/_speech-vocabulary.json` and commit it. A declared rule returns after `DELETE /vocabulary`; remove it from that file instead.
