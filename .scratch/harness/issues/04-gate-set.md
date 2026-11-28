Type: grilling
Status: resolved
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

## Answer

Settled in a grilling session on 2026-11-28. Tool facts were checked the same day: against primary sources (release notes, tool source on GitHub, Maven Central), and with local probes on JBR 25.0.4.1 + Maven 3.10.2 (Checkstyle 14.4.0, PMD 7.30.0, ArchUnit 1.5.1, JavaFX 27.0.1, TestFX 4.0.18, AtlantaFX 3.0.0).

**`verify` is `./mvnw verify` from the root, nothing more.** Every gate is bound to a Maven phase, so CI, the IDE and agents run the same thing and there is no shell logic to keep in step between Windows and Linux. Whether `.claude/scripts/` holds a thin wrapper is decided in "Claude Code configuration".
- The `docs/harness.md` pointer check is a JUnit test in `architecture`. That module now holds every repo-level check, not only ArchUnit rules.
- A pointer is a repo-relative path in backticks, optionally `file.md#heading`, in which case the heading must exist too. Java files are pointed at file granularity. `Kind` must be `build`, `test` or `prose`.
- Failure message: `docs/harness.md row '<Practice>': '<path>' does not exist; point it at the file that enforces the practice or delete the row`.

**Tool split: one rule lives in exactly one tool.** When a rule could live in several, prefer javac / Error Prone / NullAway first, then ArchUnit, then Checkstyle.
- No custom Error Prone checks. Each would need its own Maven module, javac-internal APIs, and `annotationProcessorPaths` resolved from the reactor. Revisit only for a rule nothing else can express.
- **No PMD.** PMD 7.30.0 parses Java 25, but it cannot express the comment rule below. Its `CommentContent` lets `/** */` through, misses empty comments and ignores a custom `message`.

| Tool | Rules |
|---|---|
| javac | `-Xlint:all -Werror`, as in "Toolchain on Java 25". `-Werror` also fails on Error Prone warnings. |
| Error Prone 2.53.0 | Defaults (e.g. `EmptyCatch`, `CatchAndPrintStackTrace`, `UnusedVariable`, `UnusedMethod`, `JavaUtilDate`, `SelfAssertion`), plus `-Xep:SystemOut:ERROR`, plus a curated set of off-by-default checks. The build ticket picks that set by enabling candidates and keeping those that fire only on real slop. Not `-XepAllDisabledChecksAsWarnings`: some disabled checks contradict each other (e.g. `Var` demands `@Var` annotations). Disabled checks at `SUGGESTION` severity need `-Xep:<Name>:ERROR` to fail the build. |
| NullAway 0.14.4 | As in "Toolchain on Java 25". |
| Checkstyle 14.4.0 | Comment ban; `@SuppressWarnings` ban; `IllegalCatch`, `IllegalThrows`; `AvoidStarImport`, `AvoidModuleImport`; `NestedIfDepth` max 2, `NestedForDepth` max 1, `NestedTryDepth` max 1. |
| ArchUnit 1.5.1 | Rules from "Module and package architecture", plus the anti-slop and test rules below. |
| Maven Enforcer 3.7.0 | `requireJavaVersion [25,26)`, `requireMavenVersion 3.10.2`, `requirePluginVersions`, `dependencyConvergence`, all bound to `validate`. |
| Spotless 3.12.0 | google-java-format 2.0.0 for Java, plus a generic format (LF, `endWithNewline`, `trimTrailingWhitespace`) for `*.md`, `*.sh`, `.githooks/*`, `*.properties`, `*.xml`. |

- Checkstyle runs through maven-checkstyle-plugin 3.6.0, which bundles Checkstyle 9.3 and cannot parse Java 25. Declare `com.puppycrawl.tools:checkstyle:14.4.0` as a plugin dependency. Checkstyle 14.4.0 parses `import module`, flexible constructor bodies, compact source files and `///` (verified).
- Checkstyle does not treat `///` as Javadoc (checkstyle#16100, #22782), so no `MissingJavadoc*` checks.

**Comment ban:** only `///` doc comments on interfaces (ports) and their methods are allowed. A port has no code, so its contract counts as intent. Everything else is banned in main and test code alike: `//`, `/* */`, `/** */`, empty comments, `///` on classes, records and fields, and `///` in `package-info.java`. This also bans `// NOPMD`, `// CHECKSTYLE:OFF` and commented-out code. Config, verified on every comment kind (no match inside string literals; custom message shown):

```xml
<module name="TreeWalker">
  <module name="TodoComment">
    <property name="id" value="noComments"/>
    <property name="format" value="^"/>
    <message key="todo.match" value="<instruction>"/>
  </module>
  <module name="SuppressionXpathSingleFilter">
    <property name="id" value="noComments"/>
    <property name="query" value="//INTERFACE_DEF/*[not(self::OBJBLOCK)]//COMMENT_CONTENT[starts-with(@text, '/')] | //INTERFACE_DEF/OBJBLOCK/METHOD_DEF/*[not(self::SLIST)]//COMMENT_CONTENT[starts-with(@text, '/')]"/>
  </module>
</module>
```

`@interface` (`ANNOTATION_DEF`) is not covered by the query. Javac and Error Prone already reject misplaced `///`: a dangling `///` fails `-Xlint` (`dangling-doc-comments`), and `///` in a method body fails `[NotJavadoc]`.

**Suppression ban:** no `@SuppressWarnings` anywhere, enforced by Checkstyle's `SuppressWarnings` check. Exceptions go in an allowlist of keys in the Checkstyle config, which starts empty. `@SuppressWarnings` has SOURCE retention, so ArchUnit cannot see it. Error Prone honours any check name, alt name or `"all"` in it. `this-escape` is not needed, because concrete classes are `final`. Whether agents may edit the lint config files is decided in "Claude Code configuration".

**Anti-slop rules (ArchUnit unless noted):**
1. Concrete classes are `final` (not records, enums, abstract classes or interfaces).
2. No class names ending in `Util`, `Utils`, `Helper`, `Manager` or `Impl`: "name the class for what it does, or put the method on the type it works on".
3. No `System.out`/`System.err` (Error Prone `SystemOut`), no `printStackTrace` (Error Prone), no `Thread.sleep` (ArchUnit), in main and test code alike.
4. No catching `Exception`, `Throwable` or `RuntimeException`, and no `throws Exception` (Checkstyle). No empty `catch` (Error Prone).
5. Every `static` field is `final`.
6. `Optional` only as a return type, never as a field or parameter type.
7. Nesting depth only (Checkstyle, see the table), with the message "return early or move the inner block into a method named for what it does". **No limits on method or file length, parameter count or complexity.** Those limits reward cutting a coherent method into shallow helpers and parameter-bag records. A god class or monster method that is actually hit becomes a row in the failure-mode table, and a rule only if the row recurs. An `if` inside a `for` inside a `try` passes the three per-construct checks. That gap is accepted.
8. No wildcard imports and no `import module` (Checkstyle). Spotless removes unused imports.
9. No `@Disabled` and no `org.junit.jupiter.api.Assumptions` in tests.
10. The curated Error Prone set (see the table).

**Test conventions (ArchUnit):**
- AssertJ only: no `org.junit.jupiter.api.Assertions`, `org.hamcrest..` or `junit.framework..`. Hamcrest arrives transitively with TestFX, so use is banned, not the dependency.
- Test method names read as sentences: `^[a-z][a-zA-Z0-9]*$`, no `test` prefix, at least three words (two capitals). No `@DisplayName`.
- Floats only with a tolerance: no calls to `isEqualTo(double)`, `isEqualTo(Double)` or `isEqualTo(Object)` on `AbstractDoubleAssert`, nor the float equivalents on `AbstractFloatAssert`. Message: "use isCloseTo(expected, within(tolerance))". ArchUnit sees the call with its parameter type (verified). Error Prone's `SelfAssertion` already rejects `assertThat(1.0).isEqualTo(1.0)` with literal arguments.
- **No Mockito.** Ports are interfaces, so tests use a hand-written fake that implements the port, in the test package. ArchUnit bans `org.mockito..` with that instruction. Adding Mockito is a human decision. Rejected: "Mockito on interfaces only", because ArchUnit cannot see the argument of `mock(Foo.class)`.
- **TestFX allowlist:** only the classes named in the rule may depend on `org.testfx..`. It starts with the one `ui` smoke test. A second TestFX test means editing the allowlist, which a human sees in the diff.
- **ViewModel tests are black-box:** tests in `viewmodel` may access only public members of production classes (and their own fakes). This kills "make it package-private for the test".
- `architecture` sees the other modules' test classes through `test-jar` dependencies, so every module builds a `test-jar`.
- **Prose rows, not checks:** "a ViewModel test checks externally visible behaviour, not getters or one-to-one bindings", and "assert collections through `extracting` so a failure prints values". ArchUnit cannot see the element type behind `containsExactly(Object...)` (generics are erased), and "every class has `toString`" would be boilerplate. Where the prose lives is decided in "Agent context docs".
- **No coverage gate** (JaCoCo) and no mutation testing. Coverage thresholds reward exactly the trivial tests the minimal-tests rule forbids.

**Tests under the same compiler gates:** test code compiles with the same `-Xlint:all -Werror`, Error Prone and NullAway configuration. A test class in a main package inherits that package's `@NullMarked` and is checked by NullAway. A package that exists only under `src/test/java` needs its own `package-info.java`, otherwise `RequireExplicitNullMarking` fails (all verified).

**Lint messages as instructions:** every Checkstyle module carries a `<message>`, every ArchUnit rule a `.because(...)`, every Enforcer rule a `<message>`. Each message says first what to fix at the root and then what not to do, e.g. "handle or rethrow the specific exception; do not catch Exception". Enforcer examples: "install JDK 25 and point JAVA_HOME at it", "run ./mvnw, not a system mvn". Spotless already prints "Run 'mvn spotless:apply' to fix these violations." Error Prone, NullAway and javac messages cannot be overridden (Error Prone has no flag for it) and stay as they are. One that misleads in practice becomes a failure-mode table row.

**Config as data: not in the skeleton.** There is no key yet, a ready binder would invite agents to promote values to configuration (forbidden by "Module and package architecture"), and a check with nothing to check contradicts `failOnEmptyShould`.
- The mechanism is recorded in `docs/adr/0001-config-binding.md`, and the `docs/harness.md` row "Config as data" has `Kind` `prose` and points at it until the first key exists.
- The binder, the two-way check and the `commit-msg` `Config-Key:` rule are built together with the first key a human names.
- **The mechanism:**
  - A hand-rolled binder, about 60 lines and no library. It reads a record's `RecordComponent`s and fills them from `java.util.Properties`. Types: `String`, `int`, `long`, `double`, `boolean`, `Duration`, `Path` and enums.
  - One `.properties` file per record, and the key is the component name.
  - Defaults live in the module's resources. An override file per installation lives outside the jar, since configuration by definition varies between installations. Its location is decided with the first key.
  - The two-way check has two layers. At runtime the binder fails fast on a missing key and on an unknown key. At build time one generic test binds every registered record against its default file.
  - `commit-msg` requires `Config-Key:` when the commit adds or changes a key in `src/main/resources/**/*.properties`.
- Rejected: SmallRye Config, Typesafe Config and avaje-config, which are a dependency for a handful of keys.

**`commit-msg` hook:**
- **Install:** a POSIX sh script `.githooks/commit-msg`, with the executable bit set in the index (`git update-index --chmod=+x`) for Linux and macOS clones. Git for Windows runs a `#!/bin/sh` hook through its bundled sh.
- In the root POM's `validate` phase (`<inherited>false</inherited>`), `exec-maven-plugin` runs an idempotent `git config core.hooksPath .githooks`. So the first `verify` in any clone or sandbox installs the hook. `core.hooksPath` accepts a repo-relative path.
- CI runs the same script on every commit message in the PR range, because `--no-verify` skips the local hook. Details belong to "CI specifics".
- **Rules:**
  - The header matches `<type>(<scope>)?: <summary>`, with type and scope from the sets in the map's Notes.
  - The summary is at most 72 characters and has no trailing period.
  - Line 2 is blank, and a Why body is required.
  - The last paragraph holds only `Decision:`, `Config-Key:`, `Refs:` and `Co-Authored-By:` trailers.
  - Messages starting with `Merge `, `Revert "`, `fixup! ` or `squash! ` pass.
  - The imperative mood is not checked: heuristics give false alarms.
- **Rejection message:** names the broken rule, quotes the offending line, and prints the format template, e.g. `commit-msg: header must be '<type>(<scope>): <summary>'; type is one of feat|fix|refactor|test|build|docs|chore; got: 'Added stuff.'`.

**Line endings:**
- `.gitattributes`: `* text=auto eol=lf`, `*.cmd text eol=crlf` (for `mvnw.cmd`), and `binary` for `*.png` and `*.jar`.
- No separate CRLF check. Spotless's default `lineEndings` (`GIT_ATTRIBUTES_FAST_ALLSAME`) reads `eol` from `.gitattributes`, so a CRLF file in the working tree fails `spotless:check`. This is inferred from Spotless source, and the build ticket confirms it with a probe.
- The generic Spotless format above extends this to non-Java files, which matters for the hook, because CRLF in the body of an sh script breaks it.
- The index is already all LF.

**JavaFX flags rechecked on 27.0.1** (the caveat from "Module and package architecture"):
- `javafx-base-27.0.1-win.jar` holds `javafx.beans`, `javafx.collections`, `javafx.event` and `javafx.util`, and no `javafx.application` or `javafx.scene`. Its module `requires java.desktop`.
- On the plain classpath the app warns "Unsupported JavaFX configuration" plus four restricted-method (`System::load`) lines. With the JavaFX jars on `--module-path` and `--add-modules javafx.controls --enable-native-access=javafx.graphics`, it runs without warnings, headless (`-Dglass.platform=Headless -Dprism.order=sw`) and on a real display alike.
- Launching the `Application` subclass directly from the classpath fails ("JavaFX runtime components are missing"), which is why `Launcher` is a separate class.
- **Surefire in `ui`** mirrors the launch flags: JavaFX on `--module-path` through `dependency:properties` (`${org.openjfx:javafx-base:jar:win}` and so on), plus the headless flags from "JavaFX version line", plus `--add-opens javafx.graphics/com.sun.javafx.application=ALL-UNNAMED`. Without that flag TestFX prints `IllegalAccessException` stack traces, although the test still passes. With all of them, the headless TestFX smoke test with AtlantaFX applied passes with clean output.
- There is no "zero warnings in test output" gate.
- The `win` classifier in those property names is platform-specific. The build ticket makes it per-OS, e.g. via a profile.
- `27.0.1.1` also exists on Central. The pin stays at 27.0.1, and any bump goes through `/upgrade-deps`.

**Versions found:** Checkstyle 14.4.0, maven-checkstyle-plugin 3.6.0, maven-enforcer-plugin 3.7.0, surefire 3.6.1, assertj-core 3.27.7, maven-dependency-plugin 3.11.0. testfx-junit5 4.0.18 brings hamcrest 2.1, not AssertJ.
