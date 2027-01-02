# Speak

Dictation, meetings and screen annotations run through Hex on beast without a round trip to the NAS. The NAS speech service and the agents' voice belong to [Agents](personal-assistants.md).

```mermaid
flowchart LR
  you(["You, at beast"])
  hex{{"Hex"}}
  app["Whatever window you are in"]
  meet["Meeting transcripts"]
  oc["Your OpenCode session on the NAS"]
  har["Any harness on beast"]
  vocab["Vocabulary fixes on the NAS"]
  av["Agents' voice<br/>see the Agents page"]
  g1["GAP: Hex and the agents' voice keep separate vocabulary lists"]:::gap
  you -->|"dictate, record a meeting or mark up the screen"| hex
  hex -->|"types it, using a model on beast itself"| app
  hex -->|"records"| meet
  hex -->|"sends the marked-up screen"| oc
  meet -->|"can be looked up later"| har
  vocab -->|"corrects names and terms"| av
  vocab -.- g1
  g1 -.- hex
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Dictation | Hex runs locally on beast, starts with the session and types your speech into the focused window. | [`modules/desktop/hex.nix`](../../modules/desktop/hex.nix) |
| Meetings | Hex records a meeting on beast and saves a transcript that harnesses on beast can look up. | [`modules/desktop/hex.nix`](../../modules/desktop/hex.nix) |
| Screen markup | Hex Annotate captures the screen with your marks and sends it to your OpenCode session on the NAS. | [`modules/desktop/hex.nix`](../../modules/desktop/hex.nix) |

## Dictation

Dictation stays on beast and works in whatever window has focus.

- **What goes in:** your voice on beast.
- **What comes out:** transcribed text typed at the cursor.
- **What it relies on:** if Hex or its local model stops, dictation does not work.
- **What you can change:** the model and shortcuts in `hex.nix`; Hyprland binds the keys on [Desktop](desktop.md).

## Meetings

Meetings leave a local transcript that other agents on beast can search.

- **What goes in:** meeting audio from beast.
- **What comes out:** saved transcripts; harnesses on beast look them up through Hex's MCP server or CLI, while NAS harnesses get the CLI only.
- **What it relies on:** if Hex or its model stops, recording and transcription stop.
- **What you can change:** recording shortcuts and meeting settings in `hex.nix`.

## Screen markup

Annotate turns a marked-up screen into a handoff to your NAS coding session.

- **What goes in:** a screen capture on beast with your clicks and marks.
- **What comes out:** a capture sent over SSH to your OpenCode session on the NAS.
- **What it relies on:** if SSH to the NAS or the OpenCode session is unavailable, captures do not arrive.
- **What you can change:** capture routing and the skills harnesses receive in `hex.nix`.

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Hex and the agents' voice keep separate vocabulary lists. | A name taught to Hex misses NAS transcripts, and a fix learned on the NAS misses dictation. | Make Hex the source and convert its export into the NAS declared rules file. |

Hex exports vocabulary and Global replacements in `.hexwords`, but importing back into Hex always needs its review sheet, and the NAS speech service accepts only a declared rules file with no push endpoint. A one-way converter from Hex's export into that file fits; two-way sync does not.
