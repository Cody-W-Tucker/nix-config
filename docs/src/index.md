# AI is the next forcing function

We're building a self-improving operating system with declarative NixOS as its base.

Before cell phones, the most valuable thing to know was a phone number.

Carrying around an infinite Rolodex pushed us to hold more abstract, higher-value knowledge. Each shift forced the brain to take on harder problems, and that increased IQ and opened new capability.

Until now computers haven't been capable of becoming the new form of Rolodex so we can offload the *now* lower value abstractions.

## The loop

You notice something and tell your agent in a few words, for example "dictation feels slow". The agent reads how things should work, recalls past decisions, checks the machine and proposes a change that respects the situation — feeding back into the loop below.

```mermaid
flowchart LR
    why["<b>Why</b><br/>Memories<br/>Chat sessions<br/>git commits"]
    what["<b>What</b><br/>Features<br/>Capabilities"]
    how["<b>How it fits together</b><br/>the map in this book"]
    why --- what --- how
    how -. "each part links the file it lives in" .-> what
    what -. "file path and aspect name<br/>are the search keys" .-> why
```

## How the loop works

| Rule | Here |
| --- | --- |
| All configuration is declared | Each computer lists the purposes it serves; features join those purposes from their own files. See [Den conventions](../../modules/AGENTS.md). |
| Every change traces to intent | Past sessions searchable through [deja](coding-agents.md#past-sessions) hold the decisions and reasons behind every commit. |
| No irreversible damage | Each switch is a new NixOS generation; older ones stay in the boot menu for at least 7 days, unless you delete them all with `gcCleanup`. Backups run nightly. |
| Observable | This manual maps how the parts connect; [Health](monitoring.md) watches whether they run. |
| You set the direction | Changes that pass their checks reach the NAS overnight; if the upgrade fails on a package conflict, an agent repair retries it immediately once fixed. A service degrading later is ordinary monitoring's job, and nothing rolls back automatically. New features and open questions come to you; beast changes only when you run `update`. |
| Gaps are visible | A missing connection is drawn in red on the map where you would expect it, with a way to close it. |

## Finding your way in

Each page covers one purpose. It opens with a map, then says how each part is set up, where it lives and what it depends on.

| To see | Open |
| --- | --- |
| How work gets built, and what agents share | [Harnesses](coding-agents.md), [Edit by hand](development.md) |
| What you can hand off, and what it can reach | [Agents](personal-assistants.md) |
| How what you say, write and save gets used | [Speak](voice.md), [Notes](knowledge.md), [Read](reading.md) |
| What runs your business and household | [Work](work.md), [Home](home.md) |
| How something reaches your screen or speakers | [Download](media-downloads.md), [Watch](media.md) |
| What you sit in front of | [Desktop](desktop.md) |
| What breaks if a model, a host or the network does | [Local models](local-models.md), [Network and sign-in](network.md) |
| Whether it is running, updated and copied | [Health](monitoring.md), [Updates and repair](system-updates.md), [Backups and sync](backups.md) |
