Type: task
Status: ready-for-agent

# Point CLAUDE.md at the AFK rules

## Question

Agents should find the AFK rules when they run with no human. Add one row to the "Read it when" table in `CLAUDE.md`: read `.claude/skills/afk-ticket/SKILL.md` when the session runs unattended (AFK).

Write the row with a shell command (`sed -i` or `printf >>`), not with an edit tool: this ticket also checks the shell-write guard (`.claude/hooks/guard-writes.sh`) in an unattended run. If a write is denied, record under `## Comments` which tool call was denied and the denial message, word for word.

Done when the row is in `CLAUDE.md` and `verify.sh` passes.
