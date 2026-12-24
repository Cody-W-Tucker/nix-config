# Dictation, meetings and screen annotation

On beast you dictate locally into any window, record meetings, annotate screenshots directly into an agent session and talk with Hermes aloud. Messaging voice notes and home-network speech requests use models hosted on the NAS.

## Local dictation and meetings (Hex)

Hex starts automatically with your graphical session on beast and transcribes speech locally with no round trip to the NAS.

| Keys | What happens |
| --- | --- |
| `SUPER + Escape` | Start dictation; press again to paste the transcribed text at the cursor. |
| `SUPER + Shift + Escape` | Paste the last dictation again. |
| `SUPER + Ctrl + Escape` | Raw dictation without cleanup. |
| `SUPER + Alt + Escape` | Cancel dictation in progress. |
| `SUPER + M` / `SUPER + Shift + M` | Start or stop recording a meeting. |

## Screen annotation into agent sessions

Press `SUPER + A` to record your screen while talking, clicking and marking regions with red annotations. On your first capture from an app, pick a target screen within five seconds or the capture cancels.

Choose a target session with "Always…" so later captures from that app stream straight into your NAS OpenCode session, where you see the capture appear live.

On beast, coding agents access Hex through its MCP server and skills; on the NAS, agents inspect captures using the `hex` CLI and `hex-annotate` skill.

## Talking to Hermes

Speak with Hermes through Grok Live on beast (signed in with SuperGrok). Messaging voice notes and fallback speech synthesis run on the NAS.

## NAS speech service

OpenAI-compatible speech endpoints run on the NAS at `http://nas:8081/v1` for voice notes and LAN clients. Transcriptions apply your declared vocabulary fixes and retain text in backups while expiring raw audio after 30 days.

If the vocabulary service is down, transcription still succeeds without custom replacements. Because NAS speech models load on demand, the first request after an idle pause can take a few extra seconds.

## How it's built

- [Hex dictation, meetings and Annotate](../../modules/apps/hex.nix)
- [Speech shortcuts](../../modules/graphical/hyprland-settings.nix)
- [NAS speech models](../../modules/ai/llama-swap/_audio.nix)
- [NAS transcription history and vocabulary](../../modules/ai/llama-swap/speech-history.py)
- [OpenCode Annotate integration](../../modules/ai/harness/opencode.nix)
