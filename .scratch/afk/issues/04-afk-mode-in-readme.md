Type: task
Status: ready-for-agent
Blocked by: 03

# AFK mode in README.md

## Question

Make `README.md` tell a reader of the template that the AFK mode exists and how to start it.

- In "Commands", one row for the AFK request, in the table's style: inside Claude Code, ask to work tickets of an effort in AFK mode (e.g. "work tickets 03-05 of afk in AFK mode"); the `/afk` skill checks the tickets with you, then works them unattended on branch `afk/<effort>`.
- In "Still to do", tick the "Full AFK mode" box and reword its line, which still says the harness expects a human nearby.
- The pitch quotes the counts of practices in `docs/harness.md` (total, build, test, prose). Make them match the doc as it is after "AFK rows in docs/harness.md".

Done when the row is in, the box is ticked, the counts match the doc and `verify.sh` passes.
