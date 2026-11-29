Type: task
Status: resolved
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

## Answer

Built on 2026-11-29 on Windows 11 (Git Bash), JBR 25.0.4.1. `.claude/scripts/verify.sh` prints `VERIFY: PASS`.

**Files:**
- Root `pom.xml`: `org.codehaus.mojo:versions-maven-plugin:2.25.3` (the latest release) in `pluginManagement` only, with no execution, so no lifecycle phase runs it. Its configuration: `rulesUri` `file:///${projectf.root}/config/versions-rules.xml`, `processDependencyManagementTransitive` `false`, and three property links (below).
- `config/versions-rules.xml`: one regex `ignoreVersion`, `(?i).*[-.](alpha|beta|rc|cr|ea|m|milestone|preview)([-.+]?[0-9].*)?`. It hides `28-ea+12`, `4.0.0-M1`, `5.4.0-RC2`, `4.0.0-beta-5` and `0.3.0-alpha-1` (checked in the `-X` log), and it lets `27.0.1.1` and a name like `-modular` through.
- `.claude/scripts/dependency-updates.sh`: runs `display-property-updates`, `display-dependency-updates` and `display-plugin-updates` over the whole reactor in one `./mvnw -B -ntp` call, logs to `target/dependency-updates.log`, and prints `<artifact> <current> -> <available> [patch|minor|major|new JavaFX line]`. Bash and `grep` only (no `sed` was needed). If Maven fails, it prints the `[ERROR]` lines and the log path and exits 1. If there is nothing to bump, it prints `No updates available.`.
- `.claude/skills/upgrade-deps/SKILL.md`: frontmatter `name`, a one-line human-facing `description` and `disable-model-invocation: true`. Five steps, each ending on a "Done when": list and wait for the pick, bump only that, `verify.sh` until PASS, prune `## Known failures`, commit with one `Decision:` trailer per bump. Written after loading `writing-for-agents`.

**Decisions taken while building:**
- **The rules file is wired in the POM (`rulesUri`), not passed by the script** (`-Dmaven.version.rules`). A human running a `versions:` goal by hand then gets the same filter. `file:///` plus the native Windows path (`D:\…\Project-F/config/…`) loads. A wrong path fails the goal ("Could not load specified rules"), so it cannot be dropped without anyone noticing.
- **Explicit property links for `error-prone.version`, `nullaway.version` and `google-java-format.version`.** versions-maven-plugin does not see `annotationProcessorPaths` or Spotless's `<googleJavaFormat><version>`, so without the links these three were never checked. Each `<property>` names the artifact whose versions it follows (`error_prone_core`, `nullaway`, `google-java-format`). Auto-linked properties still show up next to them.
- **`processDependencyManagementTransitive=false`.** An imported BOM (`junit-bom`) is reported as the BOM, not as each of its members.
- **A dependency or plugin line that repeats a property's `current -> available` is not printed.** A bump edits the property, so `${javafx.version}` gets one line instead of four (the property plus `javafx-base`, `-graphics` and `-controls`). Rejected: one line per artifact. The match is on the version pair, so an unrelated artifact with the exact same pair would be hidden too. That is accepted as rare.
- **The script runs the whole reactor and drops repeated lines** (rejected: `-N`, which would miss a version written into a module POM). The goals report the root's managed versions again in every module.
- **`-Dversions.outputLineWidth=200` on the script's command line**, so the plugin never wraps a long name onto a second line. It is not set in the POM, because it only matters for parsing.
- **Classification:** the first differing segment of the versions split on `.`, `-` and `+` gives `major`, `minor` or `patch`. A major change on `${javafx.version}` or `org.openjfx:*` is `new JavaFX line`. A plugin update listed under the plugin's "Require Maven X to use the following plugin updates" header gets ` (needs Maven X)` after its tag, because picking it means bumping the wrapper as well.
- **The skill adds two guards to the decided steps.** On `new JavaFX line`, it checks the minimum JDK in Gluon's release notes against `requireJavaVersion` and waits for the human if that JDK is newer (the risk recorded in "JavaFX version line"). A bump still red after two fixes (the `docs/workflow.md` protocol) is reverted and reported. The step for the wrapper and the JDK says to bump the matching Enforcer rule with it.
- **Pruning boundary:** a row goes when its `Last hit` is more than six months before the current month. The skill's example: in 2027-03, `2026-09` stays and `2026-08` goes.

**Measurements:**
- The script on the current pins (online, warm local repository: 3.7 s; first run, with the plugin download, ~5.6 s):

  ```
  ${checkstyle.version} 14.4.0 -> 14.5.0 [minor]
  ${javafx.version} 27.0.1 -> 27.0.1.1 [patch]
  ```

  Every other property and plugin is at its newest release. Hidden by the rules: JavaFX `28-ea+12`, AssertJ `4.0.0-M1`, JUnit `6.2.0-M1` and maven-compiler-plugin `4.0.0-beta-5`.
- The parser was also run on a hand-written log (not committed). `27.0.1 -> 28` gave `[new JavaFX line]`, `2.53.0 -> 3.0.0` gave `[major]`, a CRLF line parsed, a module repeat was dropped, and a plugin under a "Require Maven 4.0.0" header gave `[major] (needs Maven 4.0.0)`.
- `./mvnw -B -ntp -o verify` passed offline (BUILD SUCCESS, 5.4 s), and no `versions` line appears in its log or in `target/verify.log`.
- `/upgrade-deps` shows as a human-only skill. A headless `claude -p` in the worktree listed `upgrade-deps` in its init event's `slash_commands` and `skills`, and that model said no skill named `upgrade-deps` was available to it through the Skill tool. The skills docs (code.claude.com/docs/en/skills, checked 2026-11-29) confirm: with `disable-model-invocation: true` the description is not in context, and `name` is optional (it defaults to the directory name).

**Not verified:**
- `rulesUri` on Linux or macOS, where it becomes `file:////home/…` (four slashes). Only the human's Windows machine runs the script. If CI ever runs a `versions:` goal, check it there first.
- A full `/upgrade-deps` session (pick, bump, prune, commit). Nothing was bumped, and the failure table is still empty.
- Real plugin-update output and the "Require Maven" header. No plugin update was available, so those paths ran only on the hand-written log.
- `SKILL.md` is not under Spotless. The generic format's `*.md` include covers only the root, and this ticket kept its root `pom.xml` change inside `pluginManagement`. Adding `.claude/skills/**/*.md` to the Spotless includes is a one-line follow-up.

**Added at integration:** the root Spotless generic format now includes `.claude/skills/**/*.md`, so `SKILL.md` is formatted like the other Markdown files (the root `*.md` include does not reach it).
