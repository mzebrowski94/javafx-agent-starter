Type: task
Status: open
Blocked by: —

# Maven skeleton and compiler gates

## Question

Build the Maven skeleton with every gate that is not ArchUnit or the hook, so that `./mvnw verify` passes green.

- Maven Wrapper 3.3.4 (`only-script`, Maven 3.10.2, `distributionSha256Sum`), `.mvn/jvm.config`, parent POM `projectf-parent` with every plugin pinned, modules `core`, `viewmodel`, `ui`, `architecture` (see "Module and package architecture").
- The package skeleton and its classes from "Module and package architecture", each package with `package-info.java` (`@NullMarked`), including test-only packages.
- Compiler gates for main and test code: `-Xlint:all -Werror`, Error Prone 2.53.0 with `SystemOut:ERROR` and the curated off-by-default set (pick it by enabling candidates, keep those that fire only on real slop), NullAway 0.14.4 (see "Toolchain on Java 25").
- Checkstyle 14.4.0 through maven-checkstyle-plugin 3.6.0, with the modules and the comment-ban config from "Gate set". Every module carries a `<message>` written as an instruction. Bind `checkstyle:check` to `validate`, so every comment and suppression violation shows in the first round, before compilation, instead of after the tests.
- Spotless 3.12.0: google-java-format 2.0.0 (`<cleanup>false</cleanup>`) and the generic format for non-Java files. `.gitattributes` from "Gate set". Confirm with a probe that a CRLF working-tree file fails `spotless:check`.
- Maven Enforcer 3.7.0 in `validate` with the four rules and their messages.
- Every module builds a `test-jar`.
- Tests: the toolkit-free `MainViewModel` test and the headless TestFX smoke test (app starts, main view shows, AtlantaFX theme applied), with the surefire flags in `ui` from "Gate set". Make the JavaFX `win` classifier per-OS.
- Measure and record in the answer, as the baseline for weighing gate cost against benefit:
  - `./mvnw verify` wall time cold (first run after `clean`, dependencies already downloaded) and warm (second run).
  - The output size, in lines and roughly in tokens, of one failing run per gate layer (Enforcer, Checkstyle, javac/Error Prone/NullAway, tests, Spotless), both with plain output and with `-q`.
- Done when `./mvnw verify` passes on Windows, each gate has been seen failing once on a deliberate violation, and the measurements are recorded.
