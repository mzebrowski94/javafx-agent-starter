Type: task
Status: resolved
Blocked by: 08

# Agent docs

## Question

Write the agent docs from "Agent context docs" and the `CLAUDE.md` budget check.

- `CLAUDE.md` at the root from [the draft](../assets/05-claude-md-draft.md), and `docs/workflow.md` from [the draft](../assets/05-workflow-md-draft.md), copied as they are.
- `GLOSSARY.md` at the root: a heading, one sentence on the context, and an empty `## Language` section (domain-modeling format).
- The budget check as a JUnit test in `architecture`: `CLAUDE.md` at most 6000 characters, with the message from "Agent context docs".
- Remove the commit format block from the map's Notes and point at `CLAUDE.md` instead.
- Done when `./mvnw verify` passes, and fails with the budget message when `CLAUDE.md` is padded past 6000 characters.

## Answer

Built on 2026-11-29 on Windows 11 (Git Bash), JBR 25.0.4.1. `.claude/scripts/verify.sh` prints `VERIFY: PASS`.

**Files:**
- `CLAUDE.md` and `docs/workflow.md`, byte-for-byte copies of the [CLAUDE.md draft](../assets/05-claude-md-draft.md) (2800 characters) and the [docs/workflow.md draft](../assets/05-workflow-md-draft.md). Spotless's generic format (`*.md`, `docs/**/*.md`) leaves both unchanged.
- `GLOSSARY.md`: the heading `# Project-F`, one sentence on the context, and an empty `## Language` section, in the domain-modeling skill's format.
- `architecture/src/test/java/dev/projectf/architecture/ClaudeMdBudgetTest.java`: one test, `claudeMdStaysWithinItsCharacterBudget`. It is a plain JUnit test under the ArchUnit test rules: a `final` class, a sentence-shaped name, AssertJ only (`withFailMessage` carries the message).
- No POM change.

**Decisions taken while building:**
- **The test finds the repository root by walking up from the working directory to the first directory that holds `.mvn`.** Surefire's working directory is the module directory. The test does not walk up to the first `CLAUDE.md`: agent worktrees live inside the main checkout (`.claude/worktrees/<name>/`), so a worktree without a `CLAUDE.md` would silently measure the main checkout's copy. Rejected: a surefire `systemPropertyVariables` entry carrying `${maven.multiModuleProjectDirectory}`. It works only under Maven, and it is one more line in `architecture/pom.xml`. No root marker found throws an `IllegalStateException` that names the start directory.
- **Characters are counted as Java `char`s after `\r` is removed.** A CRLF checkout (for example `core.autocrlf=true` on a Windows CI runner) then measures the same as LF. `.gitattributes` forces LF anyway, but the test runs before `spotless:check` in `verify`, so a CRLF file would otherwise first fail as an inflated budget.
- **The root lookup is a private method in the test, not a shared helper.** "harness.md, pointer check and config ADR" is the second place that needs it, and moves it into `ProjectCode` (or a class of its own) then.

**Probe** (not committed): `CLAUDE.md` padded to 6131 characters. `verify.sh` printed 6 lines (~120 tokens) before `VERIFY: FAIL`:

```
Failures:
  ClaudeMdBudgetTest.claudeMdStaysWithinItsCharacterBudget:25 CLAUDE.md is 6131/6000 characters; delete a line that no longer changes agent behaviour; do not shorten wording or move rules into another always-loaded file
Tests run: 19, Failures: 1, Errors: 0, Skipped: 0
maven-surefire-plugin:test failed on architecture: There are test failures.
See architecture/target/surefire-reports for the individual test results.
```

The file was restored, and it is byte-identical to the draft again. `verify` is green: 19 tests in `architecture` (18 ArchUnit rules plus the budget test). The test itself takes about 0.05 s.

**References in the drafts that do not exist yet** (left as written):
- `docs/adr/` in CLAUDE.md's "Read it when". It is created by "harness.md, pointer check and config ADR" (`0001-config-binding.md`).
- The `/upgrade-deps` session in `docs/workflow.md`. It is built by "upgrade-deps skill".

No draft line contradicts a resolved decision.

**Map Notes:** the commit format block was removed from the map's Notes at integration, and the Notes now point at `CLAUDE.md`. After that, `CLAUDE.md`'s "Final message" is the only copy of the format. The `commit-msg` hook's type and scope sets must match it.

**Not verified:**
- The test run from an IDE. The `.mvn` walk is meant to work from any working directory inside the repository.
- A CRLF checkout of `CLAUDE.md`.
- The `ask` prompt for `CLAUDE.md` was not seen. The file was created and padded through the shell, which `Edit(...)` rules do not cover.
