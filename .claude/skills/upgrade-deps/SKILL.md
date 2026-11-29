---
name: upgrade-deps
description: List available dependency and plugin updates, bump the ones the human picks, verify, prune old failure rows, commit.
disable-model-invocation: true
---

# Upgrade dependencies

The human started this session to bump versions. Every version bump in the repo happens here: the human picks, you bump exactly what was picked.

1. Run `bash .claude/scripts/dependency-updates.sh` (it goes online) and show its output to the human as printed. Each line is `<artifact> <current> -> <available> [patch|minor|major|new JavaFX line]`. Then wait. Done when the human has named the lines to bump.
   - A `${name}` line is a property in the root `pom.xml`. Bumping it moves every artifact that uses it, so the script does not list those artifacts again.
   - `(needs Maven X)` after a line: the update requires a newer Maven than the wrapper's. Say so when the human picks it.
   - `new JavaFX line`: check the minimum JDK in the Gluon release notes for that JavaFX version. If it is newer than the JDK in `requireJavaVersion` (root `pom.xml`), tell the human and wait for their call before bumping.
   - The Maven Wrapper (`.mvn/wrapper/maven-wrapper.properties`) and the JDK are not on the list; they stay manual decisions of the human. Bump either one only when the human names the version, together with its Enforcer rule (`requireMavenVersion` or `requireJavaVersion` in the root `pom.xml`).
2. Bump the picked versions in the root `pom.xml`: the property, or the `<version>` in `dependencyManagement` or `pluginManagement`. Done when `git diff` shows only the picked version lines changed.
3. Run `bash .claude/scripts/verify.sh`. On a red round, follow `docs/workflow.md`. A bump that still fails after two fixes is reverted and reported to the human, together with the error. Done when it prints `VERIFY: PASS`.
4. Prune `## Known failures` in `docs/workflow.md`: delete every row whose `Last hit` (`YYYY-MM`) is more than six months before the current month. In 2027-03, `2026-09` stays and `2026-08` goes. Done when every remaining row has a `Last hit` within six months.
5. Commit; this session is the human's request to commit. Use the format in `CLAUDE.md` "Final message", type `build`. The Why paragraph names what was offered and what the human declined. Add one `Decision:` trailer per bump, e.g. `Decision: bump javafx.version to 27.0.1.1 (over staying on 27.0.1)`. Done when `git status` is clean.
