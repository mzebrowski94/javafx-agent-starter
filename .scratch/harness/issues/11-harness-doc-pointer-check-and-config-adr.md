Type: task
Status: open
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
