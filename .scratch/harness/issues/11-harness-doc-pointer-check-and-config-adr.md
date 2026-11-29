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
