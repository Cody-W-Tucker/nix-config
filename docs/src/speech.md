# Speech to text and text to speech

On beast you dictate into any window with Hex and talk with Hermes aloud. Messaging voice notes and fallback synthesis use recognition and synthesis on the NAS, and any machine at home reaches the same models over HTTP. Dictation does not: it runs locally on beast.

## Dictation

Dictation is [Hex](https://github.com/anomalyco/hex), running locally on beast with the `parakeet_unified_en` model. Hex downloads that model itself through its `hex-model` user service; it is not in the Nix store. Hex autostarts with the graphical session.

Press `SUPER + Escape`, speak, and press it again to stop. The text is pasted at the cursor.

- `SUPER + Shift + Escape` pastes the last dictation again.
- `SUPER + Ctrl + Escape` is raw dictation.
- `SUPER + Alt + Escape` cancels dictation in progress.
- `SUPER + A` starts an Annotate capture. Hex sends it over SSH to the OpenCode server on the NAS (`capture.routing.agent_host = "nas"`), so the NAS agent can inspect it afterwards. For your first capture from an app, pick a screen within five seconds or it fails, and pick a session with "Always…" so later captures from that app go straight to it.
- `SUPER + M` records a meeting; `SUPER + Shift + M` stops it.

Your coding agents also get a Hex MCP server, on beast only. It reaches Claude Code, OpenCode, Codex, Antigravity and Pi. Beast agents get Hex's hex, hex-annotate and hex-personal-commands skills. Agents on the NAS get the hex CLI and the hex-annotate skill, so the NAS OpenCode agent can run `hex annotate inspect/zoom/frames` on a capture; the NAS gets no MCP server and Hex does not autostart there.

## Talking to Hermes

Talk with Hermes through Grok Live on beast, signed in with the SuperGrok subscription. Messaging voice notes and fallback synthesis still use the NAS models below.

## Over HTTP

OpenAI-style endpoints listen on `http://nas:8081/v1`. Every Fluid transcription from any client stays on the NAS with its text and the vocabulary fixes applied. This covers voice notes and HTTP clients, not dictation on beast, which Hex handles locally. The audio is deleted after 30 days; the text is kept and backed up. When that history service is down, transcription still works without the fixes.

NAS speech models load at the first voice note or HTTP transcription request. They leave the NAS graphics card after 30 seconds without a request. The first request can take longer while they load or wait for another model.

```bash
# Speech to text
curl -s http://nas:8081/v1/audio/transcriptions -F file=@note.m4a \
  -F model=fluid-speech-pro-clean | jq -r .text

# Text to speech (voice: af_heart, or an OpenAI name such as alloy, nova)
curl -s http://nas:8081/v1/audio/speech -H 'Content-Type: application/json' \
  -d '{"model": "kokoro-82m", "input": "Hello.", "voice": "af_heart"}' -o hello.mp3

# Meeting recording, split by speaker (optional: num_speakers, min_speakers, max_speakers)
curl -s http://nas:8081/v1/audio/transcriptions -F file=@meeting.wav \
  -F model=whisper-diarization -F response_format=diarized_json | jq .
```

`whisper-diarization` handles one recording at a time, and answers a second request with `503`. While building the speaker cache, the server logs a warning for each segment shorter than 0.3 seconds and skips it. The build still succeeds with at least one usable speaker label.

## Changing it

| To change | Edit |
| --- | --- |
| Dictation keys | [`hyprland-settings.nix`](../../modules/graphical/hyprland-settings.nix) |
| Dictation behavior, model and settings | [`hex.nix`](../../modules/apps/hex.nix) |
| Declared vocabulary for NAS transcription | [`_speech-vocabulary.json`](../../modules/ai/llama-swap/_speech-vocabulary.json) |
| NAS transcription history and vocabulary fixes | [`speech-history.py`](../../modules/ai/llama-swap/speech-history.py) |
| The speech models | [`_audio.nix`](../../modules/ai/llama-swap/_audio.nix) |
