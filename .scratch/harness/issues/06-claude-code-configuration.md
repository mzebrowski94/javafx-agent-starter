Type: grilling
Status: open
Blocked by: 04, 05

# Claude Code configuration

## Question

How is Claude Code configured for this repo in `.claude/`?

- Hooks: format after edit? `verify` (or a fast subset) on Stop? Cost against benefit.
- Permissions: allowlist for `mvnw`, the scripts, and git read commands; what stays prompted.
- Project skills: a verify skill, a failure-protocol skill, others. Which earn their place, and which are just CLAUDE.md lines.
- `.claude/scripts/` layout, and Windows (Git Bash) vs Linux parity.
- The `/upgrade-deps` command from "JavaFX version line": a human-started session that lists available updates on demand (pinned `versions-maven-plugin`), lets the human pick, bumps only those, runs `verify`, and commits with `Decision:` trailers. Skill or command, and where the list comes from.
