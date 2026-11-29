Type: grilling
Status: resolved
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

## Answer

Settled in a grilling session on 2026-11-29, using the measurements recorded in "Maven skeleton and compiler gates". Claude Code facts were checked the same day against code.claude.com/docs (hooks, permissions, permission modes, skills, code mode).

**The agent verifies through `.claude/scripts/verify.sh`; CI and humans run `./mvnw verify`.** "Gate set" stands: the gates are the Maven build, and the script only makes a round cheap for an agent.
- It runs `./mvnw spotless:apply`, then `./mvnw verify` without `-q`, and writes the whole log to `target/verify.log`.
- Green: it prints the single line `VERIFY: PASS`, then writes the tree stamp (below).
- Red: it prints the filtered errors, then the log path, and exits non-zero.
- It takes no arguments. **No fast subset for now:** `-pl … -am test` is no faster than a warm full `verify` (~6 s). Revisit when a warm `verify` takes more than about 30 s. This is recorded here and in the `Decision:` trailer of the commit that adds the script, because the map is deleted at the destination and agents read history per path.
- CLAUDE.md's Done line names the script: the draft asset was amended (see "Agent context docs", Comments).

**Formatting is a step of `verify.sh`, not a hook.** Spotless therefore never costs a failed round. Rejected: a PostToolUse hook running `spotless:apply` after each edit. It costs ~2.5 s of JVM startup per edit, and it rewrites the file under the agent between its edits.

**The output filter** keeps:
- `[ERROR]` lines;
- `[WARNING] <file>:[line,col]` lines, because `-q` drops the javac lint text and leaves only "warnings found and -Werror specified";
- the test failure summary.

It drops the Help links, the `-e`/`-X` hints, `-rf :<module>` and the repeated "Failed to execute goal" block. It shortens absolute `/D:/…/Project-F/` paths to repo-relative paths and turns `\` into `/`. It does not rebuild the module prefix of the module-relative Checkstyle and Spotless paths, because the agent finds the file anyway.

**Stop hook: `.claude/hooks/stop-verify.sh`, timeout 300 s.**
1. If the input has `stop_hook_active: true`, exit 0. The agent gets one forced fix round, then may stop and report under the failure protocol ("after two failed fixes, stop"). Claude Code's own cap is 8 continuations.
2. Compute the tree stamp, a hash of `git diff HEAD` plus the content of untracked files (`git ls-files --others --exclude-standard`), excluding `.scratch/` in both. If there is no diff, or the stamp equals `target/verify.stamp`, exit 0. So a session with no diff, or one already verified, costs nothing, and editing wayfinder tickets never triggers a build.
3. Otherwise run `verify.sh`. If it is red, print its filtered output to stderr and exit 2. Claude receives that text as the reason to keep going.
- `verify.sh` and the hook compute the stamp with one shared function. `verify.sh` stamps after `spotless:apply` has run, so the stamp covers the formatted tree. `clean` deletes the stamp, so the next Stop verifies again.
- No SubagentStop hook.
- The Done line "verify passes" is therefore enforced mechanically, not only stated.

**`.claude/settings.json` (shared, tracked; `settings.local.json` stays ignored).** The rules cover `Bash(...)` only, never `PowerShell(...)`: the scripts and hooks are bash, and the REPL's `$` runs Git Bash. `./mvnw` run from PowerShell just prompts.
- **allow:** `Bash(./mvnw *)`, `Bash(.claude/scripts/*)`, `Bash(bash .claude/scripts/*)`, `Bash(git status *)`, `Bash(git diff *)`, `Bash(git log *)`, `Bash(git show *)`, `Bash(git rev-parse *)`, `Bash(git ls-files *)`, `Bash(git blame *)`, `Bash(git grep *)`.
- **deny:** `Bash(git push *)`.
- **ask**, as both `Edit(...)` and `Write(...)`: `/CLAUDE.md`, `/config/**`, `/.mvn/**`, `/.githooks/**`, `/.gitattributes`, `/pom.xml` (root only: Enforcer, compiler args, every version and every new dependency go through it; module POMs stay free), `/.claude/settings.json`, `/.claude/hooks/**`, `/.claude/scripts/**`, `/.claude/skills/**`. Not `.claude/**` as a whole, which would also catch `.claude/worktrees/` and `settings.local.json`.
  - An explicit `ask` rule prompts in every mode, `auto` and `bypassPermissions` included. In code mode the rules apply to the REPL's inner calls under their usual tool names. So editing CLAUDE.md or a gate config takes a human's yes: a confirmation, not a ban, because a task may name the file.
  - Accepted gap: Edit rules cover shell redirects (`>`, `>>`) but not `sed -i` or `tee`. Only a sandbox would close that, and such a write still shows in the diff.
- Everything else, `git commit` included, keeps the default behaviour. CLAUDE.md already says "commit only when asked".

**One project skill: `/upgrade-deps`** in `.claude/skills/upgrade-deps/SKILL.md`, with `disable-model-invocation: true`, so only a human starts it. (Custom commands are merged into skills; a skill is the current form.)
- Rejected: a `verify` skill, which would duplicate the Done line and the Stop hook, and a failure-protocol skill, which would duplicate `docs/workflow.md` (already in "Read it when").
- **Where the list comes from:**
  - `versions-maven-plugin` is pinned in the root `pluginManagement` (`requirePluginVersions` demands that anyway).
  - `config/versions-rules.xml` hides alpha, beta, RC, EA and milestone versions.
  - `.claude/scripts/dependency-updates.sh` runs `display-dependency-updates`, `display-plugin-updates` and `display-property-updates` and prints one line per update, `<artifact> <current> -> <available> [patch|minor|major|new JavaFX line]`.
  - These goals go online only when the script runs. `verify` stays offline.
- **Steps:**
  1. Print the list.
  2. The human picks.
  3. Bump only what was picked.
  4. Run `verify.sh`.
  5. Delete the `docs/workflow.md` rows whose `Last hit` is older than six months.
  6. Commit with a `Decision:` trailer per bump.
- The Maven Wrapper and the JDK are not on the list. The human decides them by hand in the same session.

**Layout and parity:**
- `.claude/scripts/` holds what the agent runs (`verify.sh`, `dependency-updates.sh`). `.claude/hooks/` holds hook entry points.
- Bash with `git`, `grep` and `sed` only. No `jq` or Python, which plain Git Bash and CI do not guarantee.
- Hooks are invoked as `bash "$CLAUDE_PROJECT_DIR/.claude/hooks/<name>.sh"`, so the executable bit and the shebang do not matter on Windows.

**Graduated:** "Claude Code settings and verify hook" and "upgrade-deps skill". "harness.md, pointer check and config ADR" is now blocked by both, because its rows point at their files.
