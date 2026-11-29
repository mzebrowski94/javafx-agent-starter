Type: task
Status: resolved
Blocked by: 05, 09, 10, 12, 13, 14

# harness.md, pointer check and config ADR

## Question

Turn `initial-rules.md` into `docs/harness.md` and make `verify` check it.

- Rewrite the rules as generic equivalents (the map's Notes). Table columns `Practice | Why | Where it lives | Kind`, where Kind is `build`, `test` or `prose`, with as few `prose` rows as possible. Delete `initial-rules.md`.
- From "Agent context docs": the "thin always-on file" row has Kind `test` and points at the `CLAUDE.md` budget test; "plan in proportion to expected pain" is a `prose` row.
- `docs/adr/0001-config-binding.md`: the config binding mechanism from "Gate set". The "Config as data" row points at it with Kind `prose`.
- ArchUnit practices point at their rule class in `architecture/src/test/java/dev/projectf/architecture/`: `FenceRulesTest.java`, `UiRulesTest.java`, `AntiSlopRulesTest.java`, `TestRulesTest.java` (see "ArchUnit rules"). The new tests in `architecture` (pointer check, `CLAUDE.md` budget) fall under those rules too: final classes, sentence-shaped names, AssertJ only.
- The pointer check as a JUnit test in `architecture`, with the pointer format and failure message from "Gate set".
- Done when `./mvnw verify` passes, and fails with the row-naming message when a pointer is broken.
- From "Agent docs": practice files are `CLAUDE.md`, `GLOSSARY.md`, `docs/workflow.md` (`## When \`verify\` or a test fails`, `## Known failures`) and `architecture/src/test/java/dev/projectf/architecture/ClaudeMdBudgetTest.java` (the "thin always-on file" row). The repo-root lookup is private in `ClaudeMdBudgetTest`; the pointer check is its second user, so move it into a shared place. It must walk up to `.mvn`, never to the first `CLAUDE.md` or `docs/`: agent worktrees live inside the main checkout, so such a search can read the wrong tree. `CLAUDE.md` already points at `docs/adr/`, which this ticket creates.
- From "commit-msg hook": the commit format practice is Kind `build` and points at `.githooks/commit-msg` (the rules); the install is the `install-git-hooks` execution in the root `pom.xml`. The `Config-Key:` rule is not built; that practice points at the config ADR.
- From "upgrade-deps skill": "every version bump in a human-started `/upgrade-deps` session" points at `.claude/skills/upgrade-deps/SKILL.md` (Kind `prose`), with `.claude/scripts/dependency-updates.sh` and `config/versions-rules.xml` behind it. "verify stays offline" has no enforcing file (it holds because `versions-maven-plugin` has no execution), so it is a `prose` row. Pruning `docs/workflow.md#known-failures` is step 4 of `SKILL.md`.

## Answer

Built on 2026-11-29 on Windows 11 (Git Bash), JBR 25.0.4.1. `.claude/scripts/verify.sh` prints `VERIFY: PASS`; `architecture` now runs 22 tests (18 ArchUnit rules, the budget test, three pointer-check tests).

**Files:**
- `docs/harness.md`: 40 rows in five tables (Context, Enforcement, Workflow, Planning, Agent behaviour), all with the header `Practice | Why | Where it lives | Kind`. Kinds: 14 `build`, 8 `test`, 18 `prose`. A short intro says the doc is for the human, defines the three Kinds and the pointer format.
- `docs/adr/0001-config-binding.md`: the mechanism from "Gate set" in the domain-modeling ADR format (one paragraph, then "The mechanism", "Considered options", "Consequences"). It says the binder, the two-way check and the `commit-msg` `Config-Key:` rule are built together with the first key a human names.
- `architecture/src/test/java/dev/projectf/architecture/RepositoryRoot.java`: `RepositoryRoot.path()`, the walk up to the first directory holding `.mvn`, moved out of `ClaudeMdBudgetTest` unchanged (same `IllegalStateException` message). Final class with a private constructor.
- `architecture/src/test/java/dev/projectf/architecture/HarnessDocPointersTest.java`: three tests, `harnessDocListsPracticesInFourColumns`, `everyHarnessDocRowHasAKnownKind`, `everyHarnessDocPointerExists`. AssertJ only (`withFailMessage`).
- `ClaudeMdBudgetTest` uses `RepositoryRoot.path()`; its message and logic are unchanged.
- `initial-rules.md` deleted. `CLAUDE.md` is unchanged (2800 characters) and does not mention `docs/harness.md`. No POM, settings or hook change.

**Decisions taken while building:**
- **The root lookup is a class of its own, `RepositoryRoot`** (over a method on `ProjectCode`, which holds ArchUnit predicates and imports `App`).
- **Every backtick span in the "Where it lives" cell is a pointer.** Plain words in that cell stay without backticks (e.g. "execution install-git-hooks" next to `pom.xml`). A row with no pointer fails. Backticks in the other columns are free.
- **Paths must match in case** (`toRealPath`, compared as a string after `relativize`), over a bare `Files.exists`, which on Windows passes `docs/Workflow.md` that would fail on a Linux runner.
- **Directories are valid pointers** (`docs/adr/`, `.claude/scripts/`, the rule package). A pointer resolving outside the repo root (`..`) counts as missing.
- **Headings are GitHub-style anchors:** lowercased, every character other than a letter, digit, space, `-` or `_` removed, spaces turned into `-`. ``## When `verify` or a test fails`` is `#when-verify-or-a-test-fails`. Duplicate-heading suffixes (`-1`) are not supported. A `#` after a non-Markdown file never matches.
- **Each test collects every problem in the doc and fails once,** one line per problem (over stopping at the first broken row), so one round fixes all of them.
- **Three tests, not one:** cell count (plus "no rows at all", the `failOnEmptyShould` stance), Kind, pointers. A row with the wrong cell count is reported only by the first, so its Kind and pointers do not add noise.
- **`build` covers every non-JUnit mechanism that stops the work:** Maven plugins and their configs, module POM dependencies, the git hook, and Claude Code settings and hooks (`ask`/`deny` rules, the Stop hook). Rejected: `build` only for Maven, which would have turned the `ask`-guarded and hook-enforced rows into `prose`.
- **Messages beyond the one from "Gate set"** keep its shape (`docs/harness.md row '<Practice>': …; <instruction>`):
  - missing path or heading: `docs/harness.md row '<Practice>': '<pointer>' does not exist; point it at the file that enforces the practice or delete the row` (the "Gate set" message, used for headings too);
  - no pointer: `… 'Where it lives' names no file; put the repo-relative path of the file that enforces the practice in backticks or delete the row`;
  - Kind: `… Kind '<kind>' is not build, test or prose; use build or test when a file enforces the practice, prose only when nothing does`;
  - cells: `… has <n> cells; write it as | Practice | Why | Where it lives | Kind | and do not use | inside a cell`.

**From `initial-rules.md` to `docs/harness.md`.** Every rule became a row, rewritten generically, or was folded into one:
- "Use code mode for orchestration" is folded into "Reusable scripts and skills" (map Notes). "Wrap verification in reusable CLIs" + "One verify command everywhere" became "One verify command" and "Reusable scripts and skills".
- "Static analysis with warnings as errors" lost its "(ADR 0005)" reference (no such ADR) and was split: formatting is its own row ("Formatting is mechanical", with `.gitattributes`).
- "Architecture tests per module" became "Architecture tests" (`UiRulesTest`) and "Fenced packages" (`FenceRulesTest`): the rules are grouped by practice, not module ("ArchUnit rules").
- "Put context in the directory structure" lost the Electron example; it points at the three module POMs.
- "Tests that read well when they fail": "Mockito only at real boundaries" became "hand-written fakes instead of Mockito" ("Gate set"); the `extracting` rule is its own `prose` row.
- "A glossary as the reuse check": `GLOSSARY.md` at the root, no building-block list in `CLAUDE.md` ("Agent context docs").
- "A contract for the final message" became "Contract-shaped commit messages" (`build`, the hook); "tuning keys" are the `Config-Key:` trailer; the gameplay wording is gone.
- "Fix architecture clashes" lost the Cursor/React example and points at `UiRulesTest`, `AntiSlopRulesTest` (no sleeping) and `CLAUDE.md#scope`, Kind `test`.
- "Give agents evidence of a legitimate, continuous environment" became "A role and a line of predecessors"; the design pillars of the thin file are folded into it (placeholder).
- Consciously dropped: only the file's opening sentence ("The initial principles…"), which is not a rule.
- New rows with no `initial-rules.md` source: "Verify before the session ends", "UI built in code, no FXML", "No suppressions", "Pinned toolchain and versions", "Every version bump in a human-started session", "`verify` stays offline", "The harness doc cannot drift", "Minimal tests", "ViewModel tests check visible behaviour", "Agents do not publish".

**Where each practice that has an enforcing file points** (for the record; `docs/harness.md` is the source):
- `test`: `ClaudeMdBudgetTest.java`, `UiRulesTest.java`, `FenceRulesTest.java`, `AntiSlopRulesTest.java` (+ `config/checkstyle.xml`, `config/errorprone.cfg`), `HarnessDocPointersTest.java`, `TestRulesTest.java` (two rows), and the clash row.
- `build`: `.claude/settings.json` (prose-rule pruning, over-fencing, no push, with the Stop hook), `.claude/scripts/verify.sh` + `pom.xml`, `.claude/hooks/stop-verify.sh`, `core/pom.xml`/`viewmodel/pom.xml`/`ui/pom.xml`, `ui/pom.xml` (no FXML), `config/errorprone.cfg` (NullAway), `config/checkstyle.xml` (comments, suppressions), `.gitattributes`, `.mvn/wrapper/maven-wrapper.properties`, `.githooks/commit-msg` + `pom.xml` (execution install-git-hooks).
- `prose` rows asked for by name: "plan in proportion to expected pain" (`docs/adr/`), "Config as data" (the ADR + `CLAUDE.md#scope`), the `/upgrade-deps` row (`SKILL.md`, `dependency-updates.sh`, `config/versions-rules.xml`), "`verify` stays offline" (`pom.xml`).

**Probes** (not committed; `docs/harness.md` restored, then `VERIFY: PASS`). One run with five breaks at once: `GLOSARY.md` (missing file), `docs/workflow.md#known-failure` (missing heading), `docs/Workflow.md#…` (wrong case), a row whose pointer lost its backticks, and Kind `docs`. `verify.sh` printed 10 lines (~300 tokens) before `VERIFY: FAIL`:

```
Failures:
  HarnessDocPointersTest.everyHarnessDocPointerExists:80 docs/harness.md row 'A glossary as the reuse check': 'GLOSARY.md' does not exist; point it at the file that enforces the practice or delete the row
docs/harness.md row 'A failure protocol': 'docs/Workflow.md#when-verify-or-a-test-fails' does not exist; point it at the file that enforces the practice or delete the row
docs/harness.md row 'A failure-mode table': 'docs/workflow.md#known-failure' does not exist; point it at the file that enforces the practice or delete the row
docs/harness.md row 'Agents do not publish': 'Where it lives' names no file; put the repo-relative path of the file that enforces the practice in backticks or delete the row
  HarnessDocPointersTest.everyHarnessDocRowHasAKnownKind:68 docs/harness.md row 'Collections asserted through `extracting`': Kind 'docs' is not build, test or prose; use build or test when a file enforces the practice, prose only when nothing does
Tests run: 22, Failures: 2, Errors: 0, Skipped: 0
maven-surefire-plugin:test failed on architecture: There are test failures.
See architecture/target/surefire-reports for the individual test results.
```

A second probe (a fifth cell on one row) gave `docs/harness.md row 'Plan in proportion to expected pain' has 5 cells; write it as | Practice | Why | Where it lives | Kind | and do not use | inside a cell` (6 lines). The three pointer tests take about 0.03 s together. The probes ran in an agent worktree inside the main checkout, whose root has no `docs/harness.md`, so the `.mvn` walk found the worktree's own copy.

**Not verified:**
- The case-exact path match on Linux and macOS, and in a checkout reached through a symlink (`toRealPath` resolves it, and `relativize` is taken from the real root, so it should hold).
- A missing `docs/harness.md` fails with a plain `NoSuchFileException`, not a row-naming message. Not probed.
- Running the tests from an IDE.
- Headings inside fenced code blocks count as anchors; duplicate headings get no `-1` anchor. Neither occurs in the pointed-at files today.
- `docs/harness.md` is not behind an `ask` rule, so an agent can satisfy the check by deleting a row, as its message allows; the deletion shows in the diff.
