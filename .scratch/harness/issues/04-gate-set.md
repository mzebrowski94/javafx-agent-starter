Type: grilling
Status: open
Blocked by: 03, 07

# Gate set

## Question

Which mechanical gates does `verify` run, and which tool enforces each rule?

- Tool split: Error Prone (+ custom checks?), Checkstyle, PMD, ArchUnit. Which rules go where.
- The anti-slop ruleset: concrete rules for Java written by agents.
- The comment ban: what is allowed (Javadoc on ports? none?) and how it is enforced.
- Test conventions as checks: AssertJ only, behaviour-named tests, explicit float tolerance, Mockito only at boundaries.
- Lint messages written as instructions: where each tool allows custom messages. ArchUnit rules and their messages are decided in "Module and package architecture" (`archunit-junit6` 1.5.1, `.because(...)` appends to the rule text).
- Config as data: the `.properties`↔record binding and the two-way check. *What* counts as configuration is decided in "Module and package architecture" (narrow; no magic-number lint); open here is only the mechanism, whether it ships in the skeleton with no real key yet, and whether `commit-msg` requires `Config-Key:` when a diff touches `*.properties`.
- The `commit-msg` hook enforcing the commit format from the map's Notes: how it is installed (`core.hooksPath`) and what its rejection message says.
- Line endings: a `.gitattributes` (e.g. `* text=auto eol=lf`) so Windows `core.autocrlf=true` cannot break `verify.sh` on Linux or make Spotless results differ per machine. Is a CRLF check part of `verify`?
- What `verify` is: `mvnw verify` alone, or a script around it (adding the `docs/harness.md` pointer check).
- Minimal tests as a rule: "JavaFX version line" allows one TestFX smoke test in `ui` plus behaviour-only ViewModel tests. What, if anything, enforces this (e.g. an ArchUnit rule confining TestFX to one package), versus a prose row. `verify` stays offline: no dependency-update check.
