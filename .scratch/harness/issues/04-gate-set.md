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
- Lint messages written as instructions: where each tool allows custom messages.
- Config as data: the `.properties`↔record binding and the two-way check.
- The `commit-msg` hook enforcing the commit format from the map's Notes: how it is installed (`core.hooksPath`) and what its rejection message says.
- Line endings: a `.gitattributes` (e.g. `* text=auto eol=lf`) so Windows `core.autocrlf=true` cannot break `verify.sh` on Linux or make Spotless results differ per machine. Is a CRLF check part of `verify`?
- What `verify` is: `mvnw verify` alone, or a script around it (adding the `docs/harness.md` pointer check).
