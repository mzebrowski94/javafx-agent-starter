Type: task
Status: open
Blocked by: 12

# upgrade-deps skill

## Question

Build the human-started `/upgrade-deps` session from "JavaFX version line" in the shape decided in "Claude Code configuration".

- Pin `versions-maven-plugin` in the root `pluginManagement`. Add `config/versions-rules.xml`, which hides alpha, beta, RC, EA and milestone versions.
- `.claude/scripts/dependency-updates.sh`: runs `display-dependency-updates`, `display-plugin-updates` and `display-property-updates`, and prints one line per update, `<artifact> <current> -> <available> [patch|minor|major|new JavaFX line]`. Bash, `grep` and `sed` only.
- `.claude/skills/upgrade-deps/SKILL.md` with `disable-model-invocation: true`. Steps: print the list; the human picks; bump only that; run `.claude/scripts/verify.sh`; delete `docs/workflow.md` rows whose `Last hit` is older than six months; commit with one `Decision:` trailer per bump. The Maven Wrapper and the JDK stay manual decisions of the human. Call the Skill tool with "writing-for-agents" when writing it.
- Done when the script prints the classified list on the current pins, `./mvnw verify` stays offline and green, and `/upgrade-deps` appears as a human-only skill.
- From "Agent docs": the failure table is `## Known failures` in `docs/workflow.md`, header `| Symptom | Cause | Action | Last hit |`, `Last hit` as `YYYY-MM`; empty so far. `docs/workflow.md` already names the `/upgrade-deps` session.
- From "commit-msg hook": the root build pins `exec-maven-plugin` 3.7.0 in `pluginManagement`; it runs the hook install on every `validate`, so a bump of it touches every build.
