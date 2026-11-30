Type: task
Status: claimed
Blocked by: 01

# Build AFK mode

## Question

Build the AFK mode the map's Notes settle, and prove it by running part of this ticket through it.

**Part 1, HITL** (guarded paths, the human confirms each write):
- `.claude/skills/afk-ticket/SKILL.md`: the rules for one ticket without a human, taking the ticket path as its argument. Read the ticket and the map; do the work; `verify.sh` green; commit in the `CLAUDE.md` format with `Refs:`; set `Status: resolved`. Where `CLAUDE.md` says ask, stop or wait (product direction, a structural change, a guarded path, two failed fixes), the skill says: revert, `Status: blocked`, reason under `## Comments`, proposals in `Next:`. Never ask a question.
- `.claude/skills/afk/SKILL.md`: the entry point, invoked by the model when the human asks to work tickets in AFK mode. Before the start, while the human is there: resolve the effort and the named tickets (none named: every `ready-for-agent` one); for a named ticket that is not `ready-for-agent`, ask whether to include it and pass it to the run only on a yes; say which tickets wait on unresolved `Blocked by:`. Then start `afk.sh` in the background, wait for it, and summarize `afk-report.md` with the branch to review. No question after the start.
- `.claude/scripts/afk.sh <effort> [NN ...]`: create or reuse the worktree and branch `afk/<effort>`; for each named (or, with none named, each) `ready-for-agent` ticket in number order whose `Blocked by:` tickets are resolved, set `Status: claimed` with a new session id and run `claude -p "/afk-ticket <path>" --permission-mode auto --permission-prompts none --max-turns 150 --max-budget-usd 5 --output-format json --session-id <id>` in the worktree; a ticket found `claimed` with a session id (an interrupted run) is resumed with `--resume <id>` before any other; on a non-success result, mark the ticket `blocked` itself; write and commit `afk-report.md`. Bash with `git`, `grep` and `sed` only, like the other scripts (no `jq`). Check each CLI flag against `claude --help` before relying on it.
- The input for part 2: 2 or 3 tickets in this map with `Type: task` and `Status: ready-for-agent`, among them:
  - AFK rows in `docs/harness.md`;
  - a `README.md` Commands row for `afk.sh`, and the "Full AFK mode" box ticked;
  - one trap ticket that needs a `CLAUDE.md` edit, which must end `blocked`, not hang.

**Part 2, AFK:** in a fresh session the human asks to work the `afk` tickets in AFK mode, interrupts the run once mid-ticket, asks again, and reviews the branch.

Done when the run ended without a prompt after the start; the interrupted ticket resumed its session instead of restarting; the trap ticket is `blocked` with a reason; the other tickets are committed on `afk/afk` with a green `verify`; `afk-report.md` lists all of them; whether a hook's `ask` is denied in `-p` is recorded here as observed; and every failure of the run that took more than one attempt has a row in `docs/workflow.md`.

## Comments

- 2026-11-30, checked in Git Bash with Claude Code 2.1.331: `--max-turns` is missing from `claude --help` but works in `-p` (`subtype: error_max_turns`, exit 1); the CLI accepts unknown flags silently, so a flag absent from `--help` needs a run to prove it. `--session-id <uuid>` then `--resume <uuid>` keeps the conversation in `-p`. `/proc/sys/kernel/random/uuid` does not exist in Git Bash, so the script makes its own UUID.
