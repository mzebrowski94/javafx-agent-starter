Type: task
Status: resolved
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

## Answer

Built on 2026-11-29 on Windows 11, JBR 25.0.4.1. `./mvnw verify` passes. Every gate was seen failing once on a deliberate violation (probes not committed). Where things live: root `pom.xml` (`projectf-parent`), `config/checkstyle.xml`, `config/errorprone.cfg`, `.mvn/`, `.gitattributes`, and the four module POMs.

**Decisions taken while building:**
- **Spotless runs in every module, with non-recursive include patterns** (`*.md`, `*.xml`, `docs/**`, `config/**`, `.githooks/*`, `src/**`, …). Rejected: a root-only execution (`<inherited>false</inherited>`). With it, `./mvnw spotless:apply` fails on the modules, and that is the very command Spotless's own failure message names.
- **Error Prone flags live in `config/errorprone.cfg`**, one flag per line, passed as `-Xplugin:ErrorProne @${maven.multiModuleProjectDirectory}/config/errorprone.cfg`. Rejected: one ~2000-character `<arg>` line. Verified that the file is read: a curated check and NullAway both fire from it. The path must not contain spaces.
- **The curated off-by-default set is 74 checks** (see the cfg file). The candidates were the 155 disabled checks of 2.53.0, read from `BuiltInCheckerSuppliers.DISABLED_CHECKS`.
  - Dropped, because they are framework-specific: Android, Dagger, Guice, Flogger, Truth, TestParameterInjector, Mockito, JSR 305 and annotation processing.
  - Dropped, because they clash with a decided rule:
    - comments: `BooleanParameter`, `ParameterComment`, `SuppressWarningsWithoutExplanation`, `MissingJavadoc`, `TraditionalJavadocToMarkdown`;
    - size limits: `TooManyParameters`;
    - covered by NullAway: `*MissingNullable`, `ReturnsNullCollection`, `AddNullMarked*`;
    - covered by Checkstyle: `WildcardImport`, `CatchingUnchecked`;
    - `RemoveUnusedImports`: google-java-format already removes unused imports, and the check has bug #6225;
    - `StaticOrDefaultInterfaceMethod`: it fires on the port factory.
  - Dropped as matters of taste, or because they contradict each other: `Var`/`Varifier`/`VarWithPrimitive`, `MethodCanBeStatic`, `PreferredInterfaceType`, `AvoidObjectArrays`, `NegativeBoolean`, `ImmutableMemberCollection`, `PreferPreconditions`, `AnnotationPosition`.
  - The other 75 candidates all passed the clean skeleton. A slop probe tripped 23 of them, among them `RedundantNullCheck`, `ThrowSpecificExceptions`, `FieldCanBeFinal`/`FieldCanBeLocal`, `UnnecessarilyFullyQualified`, `UnusedException`, `CheckedExceptionNotThrown` and `UnnecessaryFinal`. A probe of correct code tripped only `DefaultLocale`, on `String.format("%d items", n)`, which is right for UI text, so `DefaultLocale` was dropped.
- **`NonFinalStaticField` (Error Prone) now enforces "every `static` field is `final`".** Under "one rule, one tool, prefer Error Prone", that rule moves out of "ArchUnit rules".
- **`dependencyConvergence` also covers test scope** (`excludedScopes` lists only `provided`). Enforcer 3.7.0 skips test scope by default, yet a test-classpath clash is exactly what ruled out `archunit-junit5`. It found one real divergence straight away: jspecify 1.0.0 (from JUnit 6.1.3) against our 1.0.1. jspecify is now pinned in `dependencyManagement`.
- **`dependencyConvergence` ignores the custom `<message>`.** It prints "Failed while enforcing releasability." plus the dependency paths. This is a candidate row for the failure-mode table if it misleads.
- **`requireMavenVersion` is exactly `[3.10.2]`.** A system or IDE Maven fails with "Run ./mvnw …".
- **`.mvn/jvm.config` adds `-Dstdout.encoding=UTF-8 -Dstderr.encoding=UTF-8`.** Without them, Spotless's whitespace markers (`·`) and non-ASCII text came through as `�` on Windows.
- **The JavaFX module path comes from `dependency:build-classpath`** (`includeGroupIds=org.openjfx`, `includeClassifiers=${javafx.platform}`, written to `javafx.module.path`). Rejected: `dependency:properties`, whose property names contain the classifier. Five OS/arch profiles set `javafx.platform` (`win`, `linux`, `linux-aarch64`, `mac`, `mac-aarch64`). Only `win` has been run.
- **Every module builds a `test-jar`.** The execution sits in `pluginManagement` and reaches every jar module through the lifecycle, without a declaration in the module POM. The root (`pom` packaging) is skipped.
- **Port factory:** `AppInfoSource.fromManifest()` is a static interface method. This keeps `ManifestAppInfo` package-private while the composition root wires it in.
- **Manifest values:** the jar manifest carries `Implementation-Title: Project-F` and `Implementation-Version: ${project.version}`. When running from `target/classes` (`-pl … test`, or the IDE), `ManifestAppInfo` falls back to `Project-F` / `dev`.
- **`MainViewModel` does not take `UiThread`,** because nothing is asynchronous yet. `UiThread` and `FxUiThread` exist so the ArchUnit rules have classes to match, as `AppInfoSource` does.
- Spotless normalized `README.md` (CRLF → LF in the working tree, no change in the index) and trimmed the trailing blank lines of `initial-rules.md`.
- `mvnw` needs its executable bit set at commit time: `git add --chmod=+x mvnw`.

**Measurements.** Commands run from the root. Dependencies were already downloaded. Tokens are approximated as characters / 4.

| Run | Wall time | Plain output | `-q` output |
|---|---|---|---|
| `verify` green, cold (after `clean`) | 10.1–10.5 s | 236 lines, ~3.2k tokens | 0 lines |
| `verify` green, warm | 6.0–6.3 s | 218 lines, ~2.9k tokens | 0 lines |
| Enforcer: unpinned plugin in `core` | 4.0 s | 81 lines, ~1.7k tokens | 15 lines, ~280 tokens |
| Checkstyle: `//` comment + `catch (Exception)` | 3.6 s | 72 lines, ~1.3k tokens | 12 lines, ~280 tokens |
| javac lint: raw type (plus Error Prone/NullAway findings in the same file) | 4.2 s | 90 lines, ~1.4k tokens | 14 lines, ~230 tokens, **without the warning text** |
| Error Prone + NullAway: `FieldCanBeFinal` + nullable dereference | 4.9 s | 91 lines, ~1.4k tokens | 22 lines, ~420 tokens |
| Tests: one failing assertion in `viewmodel` | 7.1 s | 152 lines, ~2.1k tokens | 27 lines, ~390 tokens |
| Spotless: one misplaced brace in `viewmodel` | 7.1 s | 160 lines, ~2.2k tokens | 24 lines, ~320 tokens |
| Spotless: one whole file in CRLF (confirms the "Gate set" probe) | 6.6 s | 190 lines, ~2.6k tokens | 54 lines, ~710 tokens |
| Inner loop: `-q -pl viewmodel -am test` / `-q -pl ui -am test` | 5.8 s / 7.6 s | | 0 lines |
| `-q spotless:apply` (whole repo / one module) | 2.6 s / 2.4 s | | 0 lines |

**Observations for "Claude Code configuration":**
- **`-q` hides javac lint warnings.** Maven logs them at `WARNING`, so only "warnings found and -Werror specified" is left, and the agent cannot see what to fix. Any output filter has to keep `[WARNING] <file>:[line,col]` lines.
- **A lint warning stops the build before Error Prone and NullAway report anything.** The compiler layer can therefore cost two rounds.
- **About 9 lines (~140 tokens) of every `-q` failure are Maven boilerplate:** Help links, `-e`/`-X` hints and `-rf :module`. Compiler errors also appear twice: once in the `COMPILATION ERROR` block and again in "Failed to execute goal".
- **Path formats differ by tool.** Checkstyle and Spotless print paths relative to the module, with backslashes (`src\main\java\…` plus "on project core"). javac prints absolute `/D:/…` paths.
- **The fast subset is not faster at this size.** `-pl … -am test` takes about as long as a warm full `verify`, because JVM and plugin startup dominate. Revisit once there is real code.
- **Spotless runs in `verify`, after each module's tests.** A formatting-only failure still pays for compilation and tests (~7 s).
- **Remaining noise in plain output:**
  - one `jvnet-nexus-releases` prefix-lookup warning per run. A dependency POM of the Checkstyle plugin declares that dead repository, so every build makes one failing network call. It is hidden by `-q`.
  - three "JAR will be empty" warnings: the `core` test-jar and both `architecture` jars. They disappear once those modules have classes.
