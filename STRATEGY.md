# CodyOS Strategy

## Vision

<!-- vision: author-approved 2026-11-28 -->

`CodyOS` exists so that a person's computers get better at the work they do without anyone starting over.
It serves Cody first, who notices things in a few words, and the agents that turn those notes, and their own findings, into reviewed changes.
It turns "dictation feels slow" into a declared, checked, reversible change to the feature that owns it.
It owns exactly one thing: the declared state of its hosts, and the loop that changes that state.

### Everything is declared

Every capability a host has is a Nix declaration in a version-controlled repository.
A feature is one Den aspect, and including it on a host is how the host gets it.
Host facts stay in host files, so the aspects stay importable by someone else's hosts.
Secrets, agents, their tools, skills and memory endpoints are declared the same way as services.
Declared is not running: a claim about a host's behavior needs evidence from that host.

### Declared and stateful sides

Nix declares Hermes, its tools and its access; the workflows Hermes runs are stateful and live in Hermes.
Recurring personal work such as mail, calendar, CRM or a monthly budget is a Hermes job, not Nix code.
A coding agent asked for recurring personal work offers to hand it to Hermes instead of writing a declared service for it.
Coding harnesses carry coding skills only; personal-assistant skills ship to Hermes.

### Cody sets the direction

Cody sets the direction.
Changes that carry his intent and pass their checks reach the machines on their own, and a machine that comes up unhealthy goes back to its last good version.
The NAS follows `main` every night and rolls itself back when a switch breaks a service; beast changes only when Cody runs `update`.
New features, open review questions and changes to this strategy still come to Cody.
Agents merge their own pull requests once every check passes, and stop for Cody when the review raises a question.
An agent works on a branch in its own worktree, writes the commit message, and opens a pull request through the no-mistakes pipeline.
A mechanical input update that passes both host builds may merge on its own: Cody's own projects every night, because he already decided on those changes in their repositories, and everything else on Fridays.
Agents run without root, so no agent switches, tests or boots a configuration on a host, and none pushes to `main` outside a checked pull request.
A throwaway lab VM that an agent boots as Cody's user is not a host; it is where a change is tried before it becomes a pull request.
Every change stays reversible through NixOS generations and nightly backups.

### Every change traces to intent

The request is the intent of a change, and it travels with the change in the pull request.
Decisions and their reasons go to memory, not to comments in Nix or prose in the code.
What was tried and how it went, failures included, goes to memory too, so it resurfaces when an agent drifts the same way again.
An agent that meets a hard constraint names it and records the path it took instead, rather than waving it away in a comment.
The docs map the system as it is, one page for each purpose, read from the code: what connects to what, where each part lives, and the gaps between them.
A gap on a map is a prompt for Cody to choose what the system should be able to do next.
Docs, aspect and memory are three views of one feature, joined by its file paths and aspect name.

### Floor and ceiling

Work on the floor removes friction: an agent may open a pull request for a fault it finds recurring in session history, with that history attached.
A floor fix goes to the cause, not the symptom: agents missing a tool get a managed runtime of their own, not another package in Cody's login shell.
A cause-level floor fix with its evidence and passing host builds may merge on its own.
Work on the ceiling reaches for capabilities that the system's own shape makes obvious, even when nobody has asked for them yet.
Ceiling ideas arrive as candidates, not finished services: a ranked list built from recorded friction and saved bookmarks, on which Cody gives go or no-go and the nuance of how it should fit.
As the system learns Cody's preferences, a candidate that matches them may arrive as a pull request.
Every agent run is recorded in Langfuse, and those traces exist to be learned from; agent instructions improve from them through the `experiment` workflow, as a pull request.
A capability unlock beats a blanket rule: settled features such as dictation improve by adopting better models as they appear and by learning vocabulary over time.
A new capability without a solid local surface may learn from a larger hosted model when the local one abstains, until the local model answers on its own and the hosted path is no longer needed.

### Improvement is shown, not claimed

A change is checked by the smallest test that could catch its likely failure, and reported from that test's exit status.
A pending, skipped or source-only check is reported as exactly that.
A performance claim needs a measurement on the affected host, and a number enters the docs only when a performance question makes it part of what Cody expects.

### Compound, then subtract

Each change leaves the next one easier: one place to configure a thing, clients beside the service they call, skills beside the tool they serve.
A shared helper is welcome once its pattern is clear, even with one user today.
An existing tool that already does the job, such as deja or no-mistakes, is used before a new mechanism is invented.
Removing what no longer earns its place is progress, and a reductive cleanup is welcome when the experience stays the same or gets better.
Styling aims at perfect, but code spent managing it is a poor use of the system: take the smallest change that gets closest, usually an upstream setting, and report the rest.

### Scope

CodyOS does not choose its own direction; nothing reaches a host without a merged pull request that carries Cody's intent.
It is not a store for personal knowledge; that stays in the vault, Hindsight and deja.
Generalizing for other people's hosts is welcome when Cody's hosts keep the same experience.

A change aligns when it carries a request or recorded evidence as intent, lives in the aspect that owns the feature, is checked by evidence that fits it, and leaves the system declared, reversible and easier to change next time.
A change should be resisted when it acts on a host outside a merged pull request, switches beast without Cody running `update`, puts stateful personal workflows into Nix, adds a capability outside Nix, claims an improvement it cannot show, patches a symptom where the cause is known, or hides a hard decision in a comment instead of memory.
