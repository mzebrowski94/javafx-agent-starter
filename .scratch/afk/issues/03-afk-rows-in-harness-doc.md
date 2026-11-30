Type: task
Status: resolved
Session: 46e6627d-533c-48e8-b75e-69c7277a5aaf

# AFK rows in docs/harness.md

## Question

Add the AFK mode to `docs/harness.md`, the owner's table of practices. The AFK mode is described in the Notes of `.scratch/afk/map.md` and carried by `.claude/skills/afk/SKILL.md`, `.claude/skills/afk-ticket/SKILL.md` and `.claude/scripts/afk.sh`.

- One row per practice the AFK mode adds, each in the section it fits, with the doc's columns (Practice, Why, Where it lives, Kind). At least: unattended runs started by a request in a session (the human never runs the script; a fresh `claude -p` per ticket; one worktree and branch per effort; commits, no push); a ticket that cannot finish is blocked with a reason instead of asking; an interrupted ticket resumes its session instead of restarting.
- Follow the rules at the top of the doc. Change no existing row.

Done when the rows are in, every pointer names an existing file and `verify.sh` passes.

## Answer

Four rows added to `docs/harness.md`, no existing row changed:

- Enforcement: "Unattended sessions are fenced" (`build`): prompts off in `claude -p`, so `ask` rules act as denies; 150 turns and 5 USD per ticket.
- Workflow: "Unattended runs started by a request" (`prose`): `/afk` from a session, a fresh `claude -p` per ticket, one worktree and branch `afk/<effort>`, one commit per ticket, no push.
- Workflow: "An interrupted ticket resumes" (`prose`): session id beside `Status: claimed`, resumed in the same worktree.
- Agent behaviour: "Block, do not ask, when unattended" (`prose`).

Every pointer names `.claude/scripts/afk.sh`, `.claude/settings.json` or one of the two AFK skills, with headings `#steps`, `#one-ticket-no-human` and `#block-the-ticket` of `.claude/skills/afk-ticket/SKILL.md`. No row points at `.scratch/`, which is not permanent. Renaming those headings breaks `verify`.
