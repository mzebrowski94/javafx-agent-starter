Type: task
Status: resolved
Blocked by: 08

# ArchUnit rules

## Question

Write every ArchUnit rule in `architecture` (`archunit-junit6` 1.5.1), one test class per module, each rule with an instruction in `.because(...)`.

- The fences and UI rules from "Module and package architecture".
- The anti-slop rules from "Gate set": `final` concrete classes, banned name suffixes, `Optional` only as a return type, no `Thread.sleep`. "`static` fields are `final`" is not an ArchUnit rule: Error Prone's `NonFinalStaticField` enforces it (see "Maven skeleton and compiler gates").
- The test rules from "Gate set": AssertJ only, sentence-shaped test names and no `@DisplayName`, no `@Disabled` or `Assumptions`, float tolerance (every `isEqualTo` overload on `AbstractDoubleAssert` and `AbstractFloatAssert`), no Mockito, the TestFX allowlist, black-box ViewModel tests. Test classes are imported through the modules' `test-jar`s.
- `failOnEmptyShould` stays `true`, so every rule must match a real class in the skeleton.
- Done when `./mvnw verify` passes and each rule has been seen failing once on a deliberate violation, with its message.

## Answer

Built on 2026-11-29 on Windows 11, JBR 25.0.4.1. `./mvnw verify` passes with 18 ArchUnit rules. Each rule was seen failing once on a deliberate violation (probes not committed), and each failure named only the probe. The rules live in `architecture/src/test/java/dev/projectf/architecture/`.

**Decisions taken while building:**
- **Four rule classes grouped by practice, not one per Maven module:** `FenceRulesTest`, `UiRulesTest`, `AntiSlopRulesTest` and `TestRulesTest`. `core` has no rule of its own, most rules span every module, and the `docs/harness.md` rows point at one file per practice. Shared predicates are in `ProjectCode`. All four classes import `dev.projectf` once, and ArchUnit caches the import.
- **Main code and test code are told apart by class-file location:** `/test-classes/` or `-tests.jar!`, in `ProjectCode`. Rejected: `ImportOption.DoNotIncludeTests`, which only knows `target/test-classes` and misses the test-jars `verify` puts on the classpath.
- **The fences, the no-cycles rule and "only the composition root reaches core" apply to main code only.** A test has to build its subject's collaborators, e.g. a View test building a ViewModel with a fake core port. Test code is fenced by the test rules instead. Every other rule applies to main and test code alike, including `architecture` itself.
- **What counts as a View:** main code in a package under `dev.projectf.ui` other than `dev.projectf.ui.fx` (the adapter package). The composition root package `dev.projectf.ui` is also excluded. "Its ViewModel" means a class whose name ends in `ViewModel` and lies in `dev.projectf.viewmodel..`. Rejected: exact name pairing (`MainView` → `MainViewModel`), which would break as soon as a View is split into parts.
- **Exemptions use the composition root `App` and its nested classes** (`App$…`), so a lambda or anonymous class in `App` is exempt too.
- **Loopholes closed beyond the "Gate set" wording:**
  - `subscribe` is banned in Views next to `addListener`, because JavaFX 21+ `ObservableValue.subscribe` is the same listener.
  - `TimeUnit.sleep` is banned next to `Thread.sleep`.
  - `OptionalInt`, `OptionalLong` and `OptionalDouble` are covered next to `Optional`.
  - `@DisplayNameGeneration` is banned next to `@DisplayName`.
  - JUnit 4's `org.junit` package is banned next to the JUnit 5 `Assertions`.
- **Accepted gap:** `org.junit.jupiter.api.condition` (`@EnabledOnOs` and friends) stays allowed. CI on Linux and Windows may need it.
- **Synthetic code units are skipped by the `Optional` parameter rule.** A lambda body over a `Stream<Optional<T>>` compiles to a synthetic method with an `Optional` parameter.
- **The test-name rule covers every method meta-annotated with JUnit's `@Testable`:** `@Test`, `@ParameterizedTest`, `@RepeatedTest`, `@TestFactory` and `@TestTemplate`. Regex: `^(?!test[A-Z0-9])[a-z][a-z0-9]*([A-Z][a-z0-9]*){2,}$`.
- **Banned JUnit, TestFX, Mockito and JavaFX types are named by string, not by class literal.** ArchUnit counts a class literal as a dependency, so `TestRulesTest` would violate its own rules. Class literals are kept where they are allowed and refactor-safe: `App`, `FxUiThread`, the AssertJ assert types and `@Testable`.
- **Rule fields are `static final` in CONSTANT_CASE**, which Error Prone's `ConstantField` requires. The classes have a private constructor, which `PrivateConstructorForUtilityClass` requires. The ArchUnit engine runs them as they are.
- **The banned name suffixes form one regex,** `.*(Util|Utils|Helper|Manager|Impl)`. Rejected: five chained `haveSimpleNameEndingWith` calls, which made the rule text about 300 characters longer in every failure.
- **SLF4J is silenced by two surefire system properties in `architecture`:** `slf4j.provider=org.slf4j.helpers.NOP_FallbackServiceProvider` and `slf4j.internal.verbosity=WARN`. ArchUnit brings `slf4j-api` 2.0.19 with no provider, which printed three `SLF4J(W)` lines on every build, even with `-q`. Rejected: an `slf4j-nop` dependency, which is one more pin for `dependencyConvergence` and `/upgrade-deps`.
- `failOnEmptyShould` is at its default (`true`) with no `archunit.properties`. Every rule matches something in the skeleton.

**Rules and the probes that tripped them:**

| Class | Rule | Probe |
|---|---|---|
| Fence | `ONLY_PORTS_RECORDS_ENUMS_AND_EXCEPTIONS_CROSS_PACKAGES` | `core.probe2.User` calls a public final class in `core.probe` |
| Fence | `NO_CYCLES_BETWEEN_PACKAGES` | `core.probe` ↔ `core.probe2` (through an interface, so the fence rule passed it) |
| Ui | `ONLY_THE_COMPOSITION_ROOT_REACHES_CORE` | `ui.main.ProbeView` takes an `AppInfo` |
| Ui | `ONLY_FX_UI_THREAD_CALLS_RUN_LATER` | `Platform.runLater` in `ProbeView` |
| Ui | `VIEWS_DO_NOT_LISTEN` | `addListener` in `ProbeView` |
| AntiSlop | `CONCRETE_CLASSES_ARE_FINAL` | non-final `ProbeHelper` |
| AntiSlop | `NO_VAGUE_CLASS_NAMES` | `ProbeHelper` |
| AntiSlop | `NO_SLEEPING` | `Thread.sleep(Duration)` in a test (`Thread.sleep(1)` trips Error Prone's `PreferJavaTimeOverload` first) |
| AntiSlop | `NO_OPTIONAL_FIELDS` | a `static final Optional` field |
| AntiSlop | `NO_OPTIONAL_PARAMETERS` | a private helper taking `Optional<String>` |
| Test | `ASSERTJ_ONLY` | `Assertions.assertTrue` |
| Test | `TEST_NAMES_ARE_SENTENCES` | `testProbe`, `skippedProbe` |
| Test | `NO_DISPLAY_NAMES` | `@DisplayName` on a method |
| Test | `NO_SKIPPED_TESTS` | `@Disabled` and `Assumptions.assumeTrue` |
| Test | `FLOATS_ARE_COMPARED_WITH_A_TOLERANCE` | `assertThat(double).isEqualTo(2.5)` |
| Test | `NO_MOCKITO` | a fake `org.mockito.Mockito` in `ui` test sources |
| Test | `TESTFX_ONLY_IN_THE_ALLOWLIST` | a second `ui` test class taking an `FxRobot` |
| Test | `VIEWMODEL_TESTS_ARE_BLACK_BOX` | a `viewmodel` test calling a package-private method |

Every message has the shape `Rule '<rule text>, because <instruction>' was violated (n times):` followed by one line per violation with the file and line, e.g. `Method <…ProbeTest.testProbe()> calls method <org.assertj.core.api.AbstractDoubleAssert.isEqualTo(double)> in (ProbeTest.java:23)`. Field, class and parameter-type violations report line `0`.

**Measurements** (same method as "Maven skeleton and compiler gates"):
- `verify` green, warm, `-q`: 7.2–7.3 s (was 6.0–6.3 s), and still 0 lines of output. The ArchUnit import and the rules take about 0.9 s of that.
- One ArchUnit violation: 31 lines (~660 tokens) with `-q`, 262 lines (~3.9k tokens) plain. Of the `-q` lines, 7 are an ArchUnit stack trace and 5 repeat the violation in surefire's summary. A filter for "Claude Code settings and verify hook" can drop both.
- A concurrent build in another session clobbered `target/` once, which gave a spurious `ClassNotFoundException` for `MainViewModelTest` in `architecture`. Two sessions building one working tree at the same time is a candidate failure-mode row.
