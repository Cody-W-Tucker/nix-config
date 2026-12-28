---
name: horae
description: Read and log Cody's hours in Horae, his time tracker. Use when Cody starts work on a client's project, including any repository or folder under ~/Projects/Customers, to suggest starting a timer; when that work ends and a timer is running; and whenever he asks about hours, timers, timesheets or invoices.
---

# Horae

Horae holds the hours Cody bills clients for. Entries are his time, not yours: never log how long you ran.

## When client work starts

Only in a conversation with Cody. Skip this in reviews, pipelines, scheduled jobs and subagents.

1. Read the running timer and the projects he can track (commands below).
2. If a timer already runs for this client, say nothing.
3. If one project matches the client, suggest it in one line and carry on with the work: "Start a Horae timer on <project>, <task>?" If another timer is running, say that starting this one stops it.
4. If no project matches, say so once; you cannot create one.
5. Start the timer only after he says yes. If he says no or ignores it, do not ask again in this conversation.

When the work ends and the timer you started still runs, suggest stopping it.

If he asks you directly to log, change or delete time, do it without asking again. Ask only when the project, day or length is unclear.

## Calls

`$HORAE_URL` and `$HORAE_TOKEN` are set for you. Do not print the token.

```sh
horae() { curl -sS --fail-with-body -H "Authorization: Bearer $HORAE_TOKEN" -H "Content-Type: application/json" "$HORAE_URL/api/v1$1" "${@:2}"; }

horae /me/timer                 # empty when no timer runs
horae /me/trackable             # project and task pairs he can track today
horae /timers -d '{"project_id":"…","task_id":"…","notes":"…"}'
horae /time_entries/ID/stop -X POST
horae /time_entries -d '{"project_id":"…","task_id":"…","spent_date":"YYYY-MM-DD","minutes":90,"notes":"…"}'
horae "/time_entries?from=YYYY-MM-DD&to=YYYY-MM-DD&limit=1000"
horae /time_entries/ID -X PATCH -d '{"minutes":60}'
horae /time_entries/ID -X DELETE
```

- Durations are whole minutes. `spent_date` is Cody's calendar day.
- Lists come in pages: pass `next_cursor` back as `cursor` until it is null before adding anything up.
- Time entries can include other people's. Filter with `person_id` from `/me` for Cody's own hours.
- Submitted, approved and invoiced entries cannot be changed; report the reason in the answer's `detail`.
- Write notes a client could read on an invoice.
- `$HORAE_URL/api/v1/openapi.json` lists everything else, including invoices, which are read-only.
