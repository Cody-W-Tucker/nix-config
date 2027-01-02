# Voice

NAS speech-to-text transcription and learned vocabulary correction for Hermes voice notes. See [../models/AGENTS.md](../models/AGENTS.md) for vocabulary update steps, [Speak](../../../docs/src/voice.md), and [Agents](../../../docs/src/personal-assistants.md).

## Files here

| File | Purpose |
| --- | --- |
| [agent-voice.nix](agent-voice.nix) | `voice.transcription` aspect registering Sherpa ONNX in [llama-swap.nix](../models/llama-swap.nix) and running `speech-history` |
| [sherpa-onnx-openai-server.py](sherpa-onnx-openai-server.py) | OpenAI-compatible Whisper transcription endpoint serving Fluid Speech Pro |
| [speech-history.py](speech-history.py) | HTTP + SQLite transcription history and vocabulary correction service |
| [_speech-vocabulary.json](_speech-vocabulary.json) | Declared transcription replacement rules |
