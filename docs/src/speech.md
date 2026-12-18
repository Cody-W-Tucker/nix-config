# Speech to text and text to speech

On beast you dictate into any window and talk with Hermes aloud. Dictation, messaging voice notes, and fallback synthesis use recognition and synthesis on the NAS, and any machine at home reaches the same models over HTTP.

## Dictation

Press `SUPER + Escape`, speak, and press it again. The text is typed at the cursor, cleaned of fillers such as "um" and "uh" and some repeated words. The language is detected automatically, from 25 European languages.

Speech models load at the first dictation or voice note. They leave the NAS graphics card after 30 seconds without a request. The first request can take longer while they load or wait for another model. If nothing is typed, no speech was recognized. `SUPER + Shift + Escape` resets a stuck dictation.

### Teaching it words

When a word comes out wrong, you press `SUPER + Ctrl + Escape`. The last dictation opens in a box for fixes, and Enter confirms them. A notification shows what the service learned, and the fix applies from the next transcription to everything recognized on the NAS.

Only short swaps teach anything, such as "Nix OS" becoming "NixOS", while a rewritten sentence teaches nothing. A swap between two ordinary words, such as "their" becoming "there", is only noted, never applied, because it would be wrong elsewhere.

Punctuation around a correction stays punctuation and never becomes part of the learned swap. A declared phrase matches only as a whole phrase, so its first word alone stays unchanged.

| Command | Shows or does |
| --- | --- |
| `llama-dictate vocabulary` | Every rule in effect, grouped by correction, in the format of the vocabulary file |
| `llama-dictate suggestions` | Ordinary-word swaps noted but not applied |
| `llama-dictate forget "Nix OS"` | Stops applying a learned rule |

Learned rules live on the NAS. When you ask, an agent writes them into the repository so a rebuilt NAS starts with them. A declared rule comes back after `forget` until it is removed from that file.

## Talking to Hermes

Talk with Hermes through Grok Live on beast, signed in with the SuperGrok subscription. Dictation, messaging voice notes, and fallback synthesis still use the NAS models below.

## Over HTTP

OpenAI-style endpoints listen on `http://nas:8081/v1`. Every Fluid transcription from any client stays on the NAS with its text and the vocabulary fixes applied. The audio is deleted after 30 days; the text is kept and backed up. When that history service is down, transcription still works without the fixes.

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
| Dictation behavior | [`dictation.nix`](../../modules/ai/llama-swap/dictation.nix), [`dictation.sh`](../../modules/ai/llama-swap/dictation.sh) |
| Declared vocabulary | [`_speech-vocabulary.json`](../../modules/ai/llama-swap/_speech-vocabulary.json) |
| How fixes are learned and applied | [`speech-history.py`](../../modules/ai/llama-swap/speech-history.py) |
| The speech models | [`_audio.nix`](../../modules/ai/llama-swap/_audio.nix) |
