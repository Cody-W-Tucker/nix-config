# AI is the next forcing function

We're building a self-improving operating system with declarative NixOS as its base.

Before cell phones, the most valuable thing to know was a phone number.

Carrying around an infinite Rolodex pushed us to hold more abstract, higher-value knowledge. Each shift forced the brain to take on harder problems, and that increased IQ and opened new capability.

Until now computers haven't been capable of becoming the new form of Rolodex so we can offload the *now* lower value abstractions.

## The loop

You notice something and tell your agent in a few words, for example "dictation feels slow". The agent reads how things should work, recalls the history, and checks the machine. It proposes a change that respects the situation. You apply it with [`update`](getting-started.md). The change becomes history. Agents [search past sessions through deja](harness.md#memory) for the decisions behind it. The next prompt about that feature starts from all three views.

```mermaid
flowchart LR
    why["<b>Why</b><br/>Memories<br/>Chat sessions<br/>git commits"]
    what["<b>What</b><br/>Features<br/>Capabilities"]
    how["<b>How it is experienced</b><br/>the page in this book"]
    why --- what --- how
    how -. "Changing it names the files" .-> what
    what -. "file path and aspect name<br/>are the search keys" .-> why
```

[Claude Code, OpenCode, Codex, Pi and Antigravity CLI](harness.md) kept in sync with the same tools and MCP servers. Cross agent session search lets every harness read the other's sessions.

## How it works

| Rule                          | Here                                                                                                                            |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| All configuration is declared | Each computer is a list of features, one [Den aspect](den-native-layout.md) per feature built.                                  |
| Every change traces to intent | Past sessions searchable through [deja](harness.md#memory) hold the decisions and reasons behind every commit.                                |
| No irreversible damage        | Each switch is a new NixOS generation; older ones stay in the boot menu for at least 7 days. Backups run nightly. |
| Observable                    | Documentation records ideal User Experience (UX), [Monitoring tools](monitoring.md) ensures UX.                                 |
| A human gate on changes       | Agents propose diffs; you run `update`.                                                                                         |
