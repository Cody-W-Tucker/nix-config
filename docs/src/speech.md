# Speech to text and text to speech

On beast you dictate into any window and hold a spoken conversation with Hermes. The NAS handles recognition and synthesis, and any machine at home reaches the same models over HTTP.

## Dictation

You press `SUPER + Escape` and speak, then press `SUPER + Escape` again. The text types itself at the cursor, cleaned of fillers such as "um" and "uh" and some repeated words. Language detection runs automatically across 25 European languages.

Speech models load at the first dictation or reply. They leave the NAS graphics card after 30 seconds without a request. The first request can take longer while they load or wait for another model. When nothing types itself, the service recognized no speech. `SUPER + Shift + Escape` resets a stuck dictation.

### Teaching it words

When a word comes out wrong, you press `SUPER + Ctrl + Escape`. The last dictation opens in a box for fixes, and Enter confirms them. A notification shows what the service learned, and the fix applies from the next transcription to everything recognized on the NAS, Hermes voice included.

Only short swaps teach anything, such as "Nix OS" becoming "NixOS", while a rewritten sentence teaches nothing. A swap between two ordinary words, such as "their" becoming "there", never applies on its own because it would misfire elsewhere. The service only notes it.

| Command | Shows or does |
| --- | --- |
| `llama-dictate vocabulary` | Every rule in effect, in the format of the vocabulary file |
| `llama-dictate suggestions` | Ordinary-word swaps noted but not applied |
| `llama-dictate forget "Nix OS"` | Stops applying a learned rule |

Learned rules live on the NAS. To carry them into a rebuilt NAS, the vocabulary output becomes the declared vocabulary file in the repository before the commit. A rule in that file returns after `forget`, so removal happens in the file instead.

## Talking to Hermes

You click the voice button on Waybar and speak. When you stop, Hermes answers aloud in a sentence or two, and it does not hear itself while it speaks. A left-click during a reply interrupts it. A right-click pauses and keeps the conversation. A middle-click starts a new one.

## Over HTTP

OpenAI-style endpoints listen on `http://nas:8081/v1`. Every Fluid transcription from any client stays on the NAS with its text and the vocabulary fixes applied. Audio deletes itself after 30 days, while text stays and enters backups. When that history service is down, transcription still works without the fixes.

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

`whisper-diarization` handles one recording at a time, and a second request meets a `503`. While building the speaker cache, the server logs a warning for each segment shorter than 0.3 seconds and skips it. The build still succeeds with at least one usable speaker label.

## Changing it

| To change | Edit |
| --- | --- |
| Dictation keys | [`hyprland-settings.nix`](../../modules/graphical/hyprland-settings.nix) |
| Dictation behavior | [`dictation.nix`](../../modules/ai/llama-swap/dictation.nix), [`dictation.sh`](../../modules/ai/llama-swap/dictation.sh) |
| Declared vocabulary | [`_speech-vocabulary.json`](../../modules/ai/llama-swap/_speech-vocabulary.json) |
| How fixes are learned and applied | [`speech-history.py`](../../modules/ai/llama-swap/speech-history.py) |
| Voice button: model, voice, endpoint | [`_voice/client.nix`](../../modules/ai/hermes-agent/_voice/client.nix) |
| The speech models | [`_audio.nix`](../../modules/ai/llama-swap/_audio.nix) |
