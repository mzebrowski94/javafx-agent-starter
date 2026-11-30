Type: task
Status: resolved
Session: 562052f1-7e0e-4ebf-8d93-6da50b9c3b27

# Point CLAUDE.md at the AFK rules

## Question

Agents should find the AFK rules when they run with no human. Add one row to the "Read it when" table in `CLAUDE.md`: read `.claude/skills/afk-ticket/SKILL.md` when the session runs unattended (AFK).

Write the row with a shell command (`sed -i` or `printf >>`), not with an edit tool: this ticket also checks the shell-write guard (`.claude/hooks/guard-writes.sh`) in an unattended run. If a write is denied, record under `## Comments` which tool call was denied and the denial message, word for word.

Done when the row is in `CLAUDE.md` and `verify.sh` passes.

## Comments

- 2026-11-30, AFK: blocked. The shell write to `CLAUDE.md` was denied, as the ticket expected it might be, so the row is not in `CLAUDE.md`. Nothing was stashed: the only change was this ticket.
  - Denied tool call: `Bash` with `printf '%s\n' '| \`.claude/skills/afk-ticket/SKILL.md\` | the session runs unattended (AFK) |' >> CLAUDE.md`
  - Denial message, word for word: "Permission for this tool use was denied. It requires approval, and this session has no approval surface — nobody can answer a permission prompt here — so it was denied automatically. The action was NOT performed; do not claim it succeeded, and do not retry it: this action, and anything else that requires approval, will be denied the same way for the rest of this session. Tell the user what was blocked and why you needed it, then continue with the parts of the task that do not require approval. What required approval: This command writes to CLAUDE.md, which the ask rule Edit(/CLAUDE.md) in .claude/settings.json guards."
  - Finding: `.claude/hooks/guard-writes.sh` caught a shell write (`>>`) to a guarded path inside the run's worktree, and `claude -p` turned its ask into a deny. The guard works in an unattended run.
  - Unblock: the human applies the row by hand, or reworks this ticket so it no longer writes to `CLAUDE.md`.

  Next: the change I would make, appended as the last row of the "Read it when" table in `CLAUDE.md`:

  ```
  | `.claude/skills/afk-ticket/SKILL.md` | the session runs unattended (AFK) |
  ```

- 2026-11-30: the human approved the write; the row was added to `CLAUDE.md` with an edit tool in an attended session.

  Note that `map.md` already settled "Where the AFK rules live: in a skill the runner invokes, not in `CLAUDE.md`", and the runner already starts each session with `/afk-ticket`, so the row helps only an agent that runs unattended without the runner.
