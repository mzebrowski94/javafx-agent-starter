Type: grilling
Status: open
Blocked by: 04, 05, 08

# Claude Code configuration

## Question

How is Claude Code configured for this repo in `.claude/`?

- Hooks: format after edit? `verify` (or a fast subset) on Stop? Cost against benefit.
- Keeping gate rounds cheap (from "Gate set"; use the measurements recorded in "Maven skeleton and compiler gates"). The main cost of the gates is the number of verify-read-fix rounds and the tokens each failing round puts into context, not a run's wall time:
  - Formatting is applied automatically (a hook after edits, or `spotless:apply` in the agent's loop), so Spotless never costs a failed round.
  - Verify output carries errors only (`-q`, or a thin script that keeps each error with its file and line), not the full Maven log.
  - A fast subset for the inner loop (e.g. `./mvnw -q -pl <module> -am test`), with the full `./mvnw verify` as the done check.
- Permissions: allowlist for `mvnw`, the scripts, and git read commands; what stays prompted.
- Project skills: a verify skill, a failure-protocol skill, others. Which earn their place, and which are just CLAUDE.md lines.
- `.claude/scripts/` layout, and Windows (Git Bash) vs Linux parity.
- The `/upgrade-deps` command from "JavaFX version line": a human-started session that lists available updates on demand (pinned `versions-maven-plugin`), lets the human pick, bumps only those, runs `verify`, and commits with `Decision:` trailers. Skill or command, and where the list comes from.
- From "Agent context docs": the agent edits `CLAUDE.md` only when the task names it. Enforce this (e.g. a permissions `deny` or a hook), or leave it as the Scope line alone?
- From "Agent context docs": `/upgrade-deps` also prunes `docs/workflow.md`, deleting rows whose `Last hit` is older than six months.
