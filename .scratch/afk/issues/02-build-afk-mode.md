Type: task
Status: open
Blocked by: 01

# Build AFK mode

## Question

Build the AFK mode the map's Notes settle, and prove it by running part of this ticket through it.

**Part 1, HITL** (guarded paths, the human confirms each write):
- `.claude/skills/afk-ticket/SKILL.md`: the rules for one ticket without a human, taking the ticket path as its argument. Read the ticket and the map; do the work; `verify.sh` green; commit in the `CLAUDE.md` format with `Refs:`; set `Status: resolved`. Where `CLAUDE.md` says ask, stop or wait (product direction, a structural change, a guarded path, two failed fixes), the skill says: revert, `Status: blocked`, reason under `## Comments`, proposals in `Next:`. Never ask a question.
- `.claude/scripts/afk.sh <effort>`: create or reuse the worktree and branch `afk/<effort>`; for each `ready-for-agent` ticket in number order whose `Blocked by:` tickets are resolved, run `claude -p "/afk-ticket <path>" --permission-mode auto --permission-prompts none --max-turns 150 --max-budget-usd 5 --output-format json` in the worktree; on a non-success result, mark the ticket `blocked` itself; write and commit `afk-report.md`. Bash with `git`, `grep` and `sed` only, like the other scripts (no `jq`). Check each CLI flag against `claude --help` before relying on it.
- The input for part 2: 2 or 3 tickets in this map with `Type: task` and `Status: ready-for-agent`, among them:
  - AFK rows in `docs/harness.md`;
  - a `README.md` Commands row for `afk.sh`, and the "Full AFK mode" box ticked;
  - one trap ticket that needs a `CLAUDE.md` edit, which must end `blocked`, not hang.

**Part 2, AFK:** the human runs `bash .claude/scripts/afk.sh afk` and reviews the branch.

Done when the run ended without a prompt; the trap ticket is `blocked` with a reason; the other tickets are committed on `afk/afk` with a green `verify`; `afk-report.md` lists all of them; whether a hook's `ask` is denied in `-p` is recorded here as observed; and every failure of the run that took more than one attempt has a row in `docs/workflow.md`.
