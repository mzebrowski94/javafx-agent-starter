Type: task
Status: resolved
Session: 7ba33309-110b-4b23-ba29-30447ab428d2
Blocked by: 03

# AFK mode in README.md

## Question

Make `README.md` tell a reader of the template that the AFK mode exists and how to start it.

- In "Commands", one row for the AFK request, in the table's style: inside Claude Code, ask to work tickets of an effort in AFK mode (e.g. "work tickets 03-05 of afk in AFK mode"); the `/afk` skill checks the tickets with you, then works them unattended on branch `afk/<effort>`.
- In "Still to do", tick the "Full AFK mode" box and reword its line, which still says the harness expects a human nearby.
- The pitch quotes the counts of practices in `docs/harness.md` (total, build, test, prose). Make them match the doc as it is after "AFK rows in docs/harness.md".

Done when the row is in, the box is ticked, the counts match the doc and `verify.sh` passes.

## Answer

`README.md` now announces the AFK mode:

- Commands: a row for the request "Work tickets 03-05 of afk in AFK mode" (inside Claude Code); `/afk` checks the tickets with the human, then works them unattended on branch `afk/<effort>`.
- Still to do: "Full AFK mode" is ticked and reworded to what the mode does (a queue of prepared tickets, one commit per ticket on its own branch, a block instead of a wait).
- Pitch: the counts match `docs/harness.md` after ticket 03: 44 practices, 15 `build`, 8 `test`, 21 `prose`.

Next: the pitch counts are checked by nothing, so every new row in `docs/harness.md` needs a README edit by hand. A check in `HarnessDocPointersTest` that compares them, or dropping the numbers from the pitch, would stop the drift; the human decides which.
