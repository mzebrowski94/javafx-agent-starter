# Toolchain on Java 25

Ticket: `.scratch/harness/issues/01-toolchain-on-java-25.md`
Researched: 2026-11-28

**Question:** Does the static-analysis and build toolchain work on Java 25 today, and with which
versions and configuration? (Error Prone, NullAway in JSpecify mode, `-Xlint:all -Werror`,
Spotless with google-java-format or palantir-java-format, Maven Wrapper, Maven 3.x vs 4.x.)

## Answer in short

Yes. Every piece works on JDK 25 today **except palantir-java-format**, which cannot parse
Java 25 syntax (`import module`, compact source files). I checked this against the sources
cited below and also built a probe project on JDK 25.0.4 (see "Local verification").

| Tool | Version to use | Released | Works on Java 25? |
| --- | --- | --- | --- |
| JDK | 25 (verified with JBR 25.0.4.1, build dated 2026-08-18) | - | - |
| Maven | **3.10.2** (through the wrapper) | 2026-11-18 | Yes |
| Maven Wrapper | **3.3.4** (`only-script`) | 2025-09-08 | Yes |
| maven-compiler-plugin | **3.16.0** | 2026-08-30 | Yes |
| Error Prone (`error_prone_core`) | **2.53.0** | 2026-11-18 | Yes. JDK 25 is the main JDK in its CI |
| NullAway | **0.14.4** | 2026-11-16 | Yes. JSpecify mode needs no extra javac flag on JDK 22+ |
| JSpecify annotations | **1.0.1** | 2026-07-29 | Yes |
| spotless-maven-plugin | **3.12.0** | 2026-11-21 | Yes |
| google-java-format | **2.0.0** (or 1.37.0) | 2026-10-30 | Yes, including `import module` and instance main |
| palantir-java-format | 2.103.0 | 2026-10-27 | **No.** Fails on `import module` and compact source files |

---

## 1. Error Prone

**Latest version: 2.53.0, released 2026-11-18** (GitHub release `v2.53.0`; on Maven Central since
2026-11-18). Recent releases: 2.52.0 (2026-11-02), 2.51.0 (2026-10-22), 2.50.0 (2026-06-10).
[[releases]](https://github.com/google/error-prone/releases)
[[Maven Central metadata]](https://repo1.maven.org/maven2/com/google/errorprone/error_prone_core/maven-metadata.xml)

**Java 25 support:**

- Error Prone "must be run on JDK 21 or newer" and can still build older bytecode with
  `--release`. [[installation docs]](https://errorprone.info/docs/installation)
- JDK 21 has been the minimum since **2.43.0 (2025-10-22)**: "The minimum supported JDK version to
  run Error Prone is now JDK 21" (google/error-prone#4867).
  [[v2.43.0]](https://github.com/google/error-prone/releases/tag/v2.43.0)
- The CI matrix on `master` (read 2026-11-28) builds on `java: [ 25, 21 ]`. macOS and Windows run
  JDK 25 only, and there are extra JDK 23 and EA jobs. So JDK 25 is the main tested runtime.
  [[ci.yml]](https://github.com/google/error-prone/blob/master/.github/workflows/ci.yml)
- `-XDaddTypeAnnotationsToSymbol=true` is required **only on JDK 21**, since 2.46.0 (2026-01-08).
  **It is not needed on JDK 25.**
  [[v2.46.0]](https://github.com/google/error-prone/releases/tag/v2.46.0)
  [[installation docs]](https://errorprone.info/docs/installation)

**Maven setup (from the official installation docs):**

- `maven-compiler-plugin` `compilerArgs`: `-XDcompilePolicy=simple`, `--should-stop=ifError=FLOW`,
  and `-Xplugin:ErrorProne <check flags...>`. All Error Prone flags must go in the **same** `<arg>` as
  `-Xplugin:ErrorProne`. [[flags docs, Maven section]](https://errorprone.info/docs/flags#maven)
- Put `error_prone_core` (and NullAway) in `<annotationProcessorPaths>`. If you set
  `annotationProcessorPaths`, javac no longer finds processors on the classpath.
- `<showWarnings>true</showWarnings>` is needed for Error Prone warnings to be shown.
  [[flags docs]](https://errorprone.info/docs/flags#maven)
- JEP 396 (strong encapsulation of JDK internals) means the `jdk.compiler` internals must be opened:
  - **In-process javac (the default, `<fork>false</fork>`): put the flags in `.mvn/jvm.config`.** This
    is the exact file content from the docs:

    ```
    --add-exports jdk.compiler/com.sun.tools.javac.api=ALL-UNNAMED
    --add-exports jdk.compiler/com.sun.tools.javac.file=ALL-UNNAMED
    --add-exports jdk.compiler/com.sun.tools.javac.main=ALL-UNNAMED
    --add-exports jdk.compiler/com.sun.tools.javac.model=ALL-UNNAMED
    --add-exports jdk.compiler/com.sun.tools.javac.parser=ALL-UNNAMED
    --add-exports jdk.compiler/com.sun.tools.javac.processing=ALL-UNNAMED
    --add-exports jdk.compiler/com.sun.tools.javac.tree=ALL-UNNAMED
    --add-exports jdk.compiler/com.sun.tools.javac.util=ALL-UNNAMED
    --add-opens jdk.compiler/com.sun.tools.javac.code=ALL-UNNAMED
    --add-opens jdk.compiler/com.sun.tools.javac.comp=ALL-UNNAMED
    ```

  - **Forked javac (`<fork>true</fork>` or `maven-toolchains-plugin`):** pass the same flags as
    `-J--add-exports=...` / `-J--add-opens=...` entries in `compilerArgs` instead.
  [[installation docs]](https://errorprone.info/docs/installation)
- Windows caveat: multi-line `<arg>` values do not work when `<fork>` is enabled
  (google/error-prone#4256, open). Keep the `-Xplugin:ErrorProne ...` argument on one line, or move
  the flags into an `@errorprone.cfg` argument file (supported since 2.48.0, 2026-02-27).
  [[flags docs]](https://errorprone.info/docs/flags#maven)
  [[v2.48.0]](https://github.com/google/error-prone/releases/tag/v2.48.0)
- The docs' sample still shows `maven-compiler-plugin` 3.11.0 and `<source>/<target>`. For JDK 25
  use a current 3.x plugin and `<maven.compiler.release>25</maven.compiler.release>`. This was
  verified locally with 3.16.0.

**Known Java 25 issues to be aware of (still open on 2026-11-28):**

- google/error-prone#6225 (opened 2026-10-21): `RemoveUnusedImports` treats imports used only in
  Markdown doc comments (`///`, JEP 467) as unused when javac runs in-process, which is Maven's
  default. That check is off by default, so leave it off.
  [[#6225]](https://github.com/google/error-prone/issues/6225)
- google/error-prone#5701 (opened 2026-04-05): the `MAIN_METHOD` matcher does not yet know about JDK
  25 instance main methods. This only matters for checks that special-case `main`.
  [[#5701]](https://github.com/google/error-prone/issues/5701)

## 2. NullAway in JSpecify mode

**Latest version: 0.14.4, released 2026-11-16.** It is mostly a bug-fix release, and "Some changes
may lead to new errors being reported in code that previously passed NullAway".
[[CHANGELOG]](https://github.com/uber/NullAway/blob/master/CHANGELOG.md)
[[releases]](https://github.com/uber/NullAway/releases)

**Requirements:** JDK 17+ and Error Prone 2.36.0+ (since 0.13.0). The official compatibility table
lists "JDK 21 or later → Error Prone 2.36.0 and later → NullAway 0.13.0 and later", and says that
on JDK 22 or later "JSpecify mode needs no extra javac flag".
[[README]](https://github.com/uber/NullAway/blob/master/README.md)
[[Compatibility wiki]](https://github.com/uber/NullAway/wiki/Compatibility)
NullAway's own changelog records "Update CI to run builds on JDK 25" (0.13.0 maintenance, #1422)
and "Compile with JDK 25" (0.12.x, #1303).

**Flags** [[Configuration wiki]](https://github.com/uber/NullAway/wiki/Configuration):

- `-Xep:NullAway:ERROR`: NullAway issues are warnings by default. This raises them to errors.
- **Exactly one** of the two options below is required. Passing neither or both "fails the build as
  NullAway loads".
  - `-XepOpt:NullAway:OnlyNullMarked=true` (since 0.12.3): only `@NullMarked` code is treated as
    annotated, "in accordance with the JSpecify specification".
  - `-XepOpt:NullAway:AnnotatedPackages=com.example`: package-prefix based. `@NullMarked` code is
    still treated as annotated when this is used.
- `-XepOpt:NullAway:JSpecifyMode=true`: "fuller JSpecify checking", including generics. It is
  "still under development and may report false positive warnings". It also turns on
  `AcknowledgeRestrictiveAnnotations`.
  [[JSpecify Support wiki]](https://github.com/uber/NullAway/wiki/JSpecify-Support)
- `-XepOpt:NullAway:JSpecifyExperimental=true` (since 0.14.0, 2026-08-21) is optional and off by
  default. It turns on the jspecify/jdk JDK models, wildcard handling, and inference-failure
  warnings. The maintainers say it "leads to many new errors in existing projects (mostly from the
  new JDK models)". It is a reasonable opt-in for a new codebase with no legacy errors, but it is
  not needed.
- JDK requirement for JSpecify mode: the running javac must be JDK 22+, or JDK 21.0.8+ / 17.0.19+ with
  `-XDaddTypeAnnotationsToSymbol=true` (OpenJDK builds only, not Oracle JDK). Otherwise NullAway
  fails with an `IllegalStateException`. **On JDK 25 nothing extra is needed.**
  [[JSpecify Support wiki]](https://github.com/uber/NullAway/wiki/JSpecify-Support#supported-jdk-versions)

**How this works with `@NullMarked` in `package-info.java`:**

- With `OnlyNullMarked=true`, NullAway checks only code inside a `@NullMarked` scope. NullAway
  "performs no checks in `@NullUnmarked` code", and unmarked code counts as unmarked.
  [[Configuration wiki]](https://github.com/uber/NullAway/wiki/Configuration)
- JSpecify: a package `@NullMarked` in `package-info.java` "has no effect on 'subpackages'". **Every
  package needs its own `package-info.java`.** The nearest enclosing `@NullMarked`/`@NullUnmarked`
  wins. (A module-level `@NullMarked` in `module-info.java` covers the whole module, but has no
  effect for consumers who put the library on the class path.)
  [[JSpecify @NullMarked javadoc]](https://jspecify.dev/docs/api/org/jspecify/annotations/NullMarked.html)
- Guard against a forgotten `package-info.java`: NullAway ships the `RequireExplicitNullMarking`
  checker (since 0.12.13). It reports any top-level class that is not explicitly `@NullMarked` or
  `@NullUnmarked`, either directly, through its package, or through its module. It is off by
  default. Enable it with `-Xep:RequireExplicitNullMarking:ERROR`.
  [[JSpecify Support wiki]](https://github.com/uber/NullAway/wiki/JSpecify-Support#requireexplicitnullmarking-checker)
  This was verified locally: a class in a package without `package-info.java` failed the build with
  this check.
- Type-use placement is enforced in and out of JSpecify mode (the `LegacyAnnotationLocations`
  escape hatch was removed in 0.14.0). Write `String @Nullable []` for a nullable array, and
  `@Nullable String[]` for an array of nullable elements.
- Optionally, `-Xep:JSpecifyUnrecognizedAnnotationLocation:ERROR` (since 0.14.2) flags `@Nullable`
  placed where JSpecify gives it no meaning. It is off by default.

## 3. `-Xlint:all -Werror` together with Error Prone

JDK 25 javac lint keys (from the JDK 25 `javac` man page): `auxiliaryclass, cast, classfile,
dangling-doc-comments, deprecation, dep-ann, divzero, empty, exports, fallthrough, finally,
identity, incubating, lossy-conversions, missing-explicit-ctor, module, opens, options,
output-file-clash, overloads, overrides, path, preview, processing, rawtypes, removal, restricted,
requires-automatic, requires-transitive-automatic, serial, static, strictfp, synchronization
(deprecated alias of identity), text-blocks, this-escape, try, unchecked, varargs`. Every key except
`all`, `none` and `path` can be used in `@SuppressWarnings`.
[[javac JDK 25]](https://docs.oracle.com/en/java/javase/25/docs/specs/man/javac.html)

What matters in practice:

- **`-Werror` also fails the build on Error Prone WARNING-level findings.** Error Prone reports
  through javac diagnostics, so this setup turns every enabled Error Prone warning into a build
  failure. This was verified locally: one `[ReferenceEquality]` warning gave "warnings found and
  -Werror specified" and BUILD FAILURE. That is usually what you want for a new project. Tune
  individual checks with `-Xep:<Check>:OFF|WARN|ERROR`. Do not use `-XepAllErrorsAsWarnings`
  together with `-Werror`.
  [[flags docs]](https://errorprone.info/docs/flags)
- **`this-escape`** (javac 21+) fires on constructors of non-final public classes that call
  overridable methods. This was verified locally on JDK 25 under Maven + Error Prone, and it failed
  the build with `-Werror`. Handle it on purpose: make classes `final` by default, which also fits
  JSpecify/NullAway initialization rules. Use `@SuppressWarnings("this-escape")` only where needed,
  or `-Xlint:all,-this-escape` project-wide if you must. Note that the Maven compiler plugin prints
  this warning without the `[this-escape]` prefix ("possible 'this' escape before subclass is fully
  initialized"). The first probe run also showed it only after the Error Prone warning was fixed, so
  expect to fix lints one round at a time.
- **`processing`** ("No processor claimed any of these annotations") **does not fire** with only
  Error Prone + NullAway in `annotationProcessorPaths`. Neither of them (nor their transitive jars)
  registers a `javax.annotation.processing.Processor`. This was verified locally: no such
  `META-INF/services` entry exists in the resolved jars, and the probe built cleanly with
  `@NullMarked` present. **As soon as you add a real annotation processor** (AutoValue, Immutables,
  MapStruct, record-builder, and so on), javac 25 emits
  `[processing] No processor claimed any of these annotations: ...` for any other annotation that
  is not retained only at source level, and `-Werror` fails the build. This was verified with a
  dummy processor. Then use `-Xlint:all,-processing`, which is the common choice, or
  `-Xlint:-processing`.
- **`dangling-doc-comments`** (JDK 23+) fires on a `///` or `/** */` comment that is not attached to
  a declaration, for example after an annotation and before the class (verified on JDK 25). This
  mostly matters once Markdown doc comments are used. Keep `///` for real documentation and use
  `//` everywhere else.
- **`options`** stays quiet when you compile with `--release 25` (`maven.compiler.release`). Using
  `-source/-target` without `--release` can produce `[options]` warnings, so always use `release`.
- `serial`, `rawtypes`, `unchecked`, `cast`, `deprecation`, `removal` and `fallthrough` are not
  special to Java 25. They fire on real findings, and in a new codebase they are worth keeping.
- Order of arguments: `-Xlint:all` and `-Werror` are ordinary javac args. Put them in `compilerArgs`
  next to `-XDcompilePolicy=simple`. Error Prone flags must stay inside the `-Xplugin:ErrorProne`
  argument.

## 4. Spotless for Maven: google-java-format vs palantir-java-format

**spotless-maven-plugin 3.12.0, released 2026-11-21.** "Spotless requires Maven to be running on JRE
17+." Since 3.11.0 (2026-11-02) the default google-java-format is 2.0.0, with new
`<cleanup>` and `<maxLineLength>` options. In 3.12.0, `<removeUnusedImports>` and
`<googleJavaFormat>` "no longer remove imports that are only used by links in Markdown doc comments
(`///`, JDK 23+)" (#3161). The default palantir version was bumped to 2.103.0.
[[plugin-maven CHANGES.md]](https://github.com/diffplug/spotless/blob/main/plugin-maven/CHANGES.md)
[[plugin-maven README]](https://github.com/diffplug/spotless/blob/main/plugin-maven/README.md)

### google-java-format: supports Java 25 syntax

- **2.0.0 (2026-10-30)**: new layout engine and better lambda formatting. It adds a `--cleanup`
  pass that is **on by default** and removes redundant semicolons, empty `()` on annotations, and
  parentheses around a single lambda parameter. It "reformats more existing code than a typical
  release". That does not matter for an empty repo. Turn cleanup off in Spotless with
  `<cleanup>false</cleanup>`.
  [[v2.0.0]](https://github.com/google/google-java-format/releases/tag/v2.0.0)
- Java 25 syntax: "Initial support for `import module`" in **1.30.0 (2025-10-13)**, and
  "Support Java 25 Instance Main Methods (JEP 512)" in **1.34.0 (2026-02-03)**. Markdown Javadoc
  formatting improved through 1.36.x and 1.37.0.
  [[releases]](https://github.com/google/google-java-format/releases)
- The minimum runtime has been JDK 21 since 1.29.0 (2025-10-03). It needs no `--add-exports` on JDK
  17+ (since 1.15.0).
- Verified locally: Spotless 3.12.0 + GJF 2.0.0 on JDK 25 formatted and passed `spotless:check` on
  a file with `import module java.base;`, a flexible constructor body (statements before `super()`,
  JEP 513), and Markdown doc comments.
- If you want the older, stable layout engine, 1.37.0 (2026-10-01) also handles all Java 25 syntax.

### palantir-java-format: does not support Java 25 syntax (as of 2.103.0)

- Latest on Maven Central is 2.103.0 (2026-10-27). The latest GitHub release notes are for 2.102.0
  (2026-10-05). The 2.103.0 tag only contains dependency upgrades.
  [[releases]](https://github.com/palantir/palantir-java-format/releases)
- It **runs** on JDK 25 (the JDK 25 runtime `NoSuchMethodError` was fixed in 2.71.0, 2025-07-16), but
  it cannot **parse** final Java 25 language features:
  - palantir/palantir-java-format#1506 "Support for module import" is open (opened 2025-12-15, last
    updated 2026-11-23). The error is `Expected ; after import`.
    [[#1506]](https://github.com/palantir/palantir-java-format/issues/1506)
  - palantir/palantir-java-format#1701 is open (2026-06-25): it "cannot parse JEP 512 compact
    source files / instance `main` on JDK 25".
    [[#1701]](https://github.com/palantir/palantir-java-format/issues/1701)
  - palantir/palantir-java-format#1835 is open (2026-10-24): with JDK 25, Spotless and Maven, a long
    Markdown Javadoc comment makes the formatter fail.
    [[#1835]](https://github.com/palantir/palantir-java-format/issues/1835)
  - The fix PR #1707 "Format module imports, compact source files, and unnamed patterns" has been
    open since 2026-07-03 and is not merged.
- Reproduced locally: Spotless 3.12.0 + palantir 2.103.0 on JDK 25 gave `FormatterException: error:
  Expected ; after import` and BUILD FAILURE on the same probe file.

**Verdict: use google-java-format.** Palantir would be a blocker the first time someone writes
`import module` or a Markdown doc comment.

## 5. Maven Wrapper and Maven 3.9.x vs 3.10.x vs 4.x

**Maven Wrapper: 3.3.4** (`maven-wrapper-plugin` on Central since 2025-09-08; the site was last
published 2025-09-08). Install with `mvn wrapper:wrapper` (optionally `-Dmaven=3.10.2`). The default
`only-script` type adds just `mvnw`/`mvnw.cmd` and `.mvn/wrapper/maven-wrapper.properties`, with no
jar. The docs say "the wrapper should work with any Maven 3.x version or later". Pin integrity with
`distributionSha256Sum`. [[Maven Wrapper docs]](https://maven.apache.org/tools/wrapper/)

Generated locally with Maven 3.10.2:

```properties
wrapperVersion=3.3.4
distributionType=only-script
distributionUrl=https://repo.maven.apache.org/maven2/org/apache/maven/apache-maven/3.10.2/apache-maven-3.10.2-bin.zip
```

**Which Maven?** [[download page]](https://maven.apache.org/download.cgi)
[[release history]](https://maven.apache.org/docs/history.html)

- **3.10.2 (2026-11-18)**: "the latest release. It is the recommended version for all users." It
  needs JDK 8+ to run. The Maven team maintains the last two GA lines, 3.10.x and 3.9.x.
- **3.9.16 (2026-05-13)**: still maintained, but it is the older line.
- **4.0.0-rc-7 (2026-09-24)**: "it is **NOT** safe for production use". It needs JDK 17+. Maven 4
  pairs with `maven-compiler-plugin` 4.0.0-beta-5 (2026-08-26), which is also pre-release.
- What 3.10.0 (2026-09-27) changed compared with 3.9: Maven Resolver 2.x; **stricter POM
  validation** (many 3.9 warnings, such as duplicate dependencies or plugins, now fail the build);
  breadth-first classpath ordering; and **the Super POM no longer provides plugin management**
  ("each project should have its own plugin management"). It also has reproducible builds on by
  default (a default `project.build.outputTimestamp`), UTF-8 default encodings, and
  `MAVEN_PROJECTBASEDIR` usable in `.mvn/jvm.config`.
  [[3.10.0 release notes]](https://maven.apache.org/docs/3.10.0/release-notes.html)
  For a new project these changes are all harmless or helpful. Pin every plugin version in the POM.

**Recommendation: Maven 3.10.2 through Wrapper 3.3.4.** 3.10 is the recommended GA line, and
`.mvn/jvm.config` (needed for Error Prone) works the same as on 3.9. Not Maven 4 until it is GA.
Do not start on 3.9.x: it is the older maintenance line, and moving to 3.10 later brings the
stricter validation anyway.

---

## Local verification (2026-11-28)

I built a probe project (not committed) on Windows 11 with JBR 25.0.4.1 (OpenJDK 25, build dated
2026-08-18). It used Maven 3.10.2 through Wrapper 3.3.4, maven-compiler-plugin 3.16.0, Error Prone
2.53.0, NullAway 0.14.4 (`OnlyNullMarked` + `JSpecifyMode` + `RequireExplicitNullMarking`), JSpecify
1.0.1, and Spotless 3.12.0 with GJF 2.0.0. It compiled with `--release 25 -Xlint:all -Werror`.

| Probe | Result |
| --- | --- |
| `./mvnw clean verify spotless:check` with a `@NullMarked` package and Java 25 syntax (`import module`, flexible constructor body, `///` docs) | BUILD SUCCESS, no warnings |
| Dereference of a `@Nullable` parameter | `[NullAway] dereferenced expression 's' is @Nullable`, build fails |
| `new IllegalStateException(...)` without `throw` | `[DeadException]`, build fails |
| `a == b` on Strings (an Error Prone WARNING) | `[ReferenceEquality]` + "warnings found and -Werror specified", build fails |
| Overridable call in the constructor of a non-final public class | `this-escape` warning, build fails under `-Werror` |
| Class in a package without `package-info.java` | `[RequireExplicitNullMarking]`, build fails |
| `-XDaddTypeAnnotationsToSymbol=true` omitted | Not needed on JDK 25. No NullAway `IllegalStateException` |
| `[processing]` lint | Not emitted with only Error Prone + NullAway; emitted (and fatal) once any real processor is on the path |
| Spotless + palantir-java-format 2.103.0 | `Expected ; after import`, build fails |

No blockers for the recommended stack.

---

## Recommended configuration

**Versions (as of 2026-11-28):** JDK 25 · Maven 3.10.2 · Maven Wrapper 3.3.4 (`only-script`) ·
maven-compiler-plugin 3.16.0 · Error Prone 2.53.0 · NullAway 0.14.4 · JSpecify 1.0.1 ·
spotless-maven-plugin 3.12.0 · google-java-format 2.0.0.

Bootstrap the wrapper once, with any local Maven:

```sh
mvn -N wrapper:wrapper -Dmaven=3.10.2
```

`.mvn/jvm.config` (copied from the Error Prone docs; needed because javac runs in-process):

```
--add-exports jdk.compiler/com.sun.tools.javac.api=ALL-UNNAMED
--add-exports jdk.compiler/com.sun.tools.javac.file=ALL-UNNAMED
--add-exports jdk.compiler/com.sun.tools.javac.main=ALL-UNNAMED
--add-exports jdk.compiler/com.sun.tools.javac.model=ALL-UNNAMED
--add-exports jdk.compiler/com.sun.tools.javac.parser=ALL-UNNAMED
--add-exports jdk.compiler/com.sun.tools.javac.processing=ALL-UNNAMED
--add-exports jdk.compiler/com.sun.tools.javac.tree=ALL-UNNAMED
--add-exports jdk.compiler/com.sun.tools.javac.util=ALL-UNNAMED
--add-opens jdk.compiler/com.sun.tools.javac.code=ALL-UNNAMED
--add-opens jdk.compiler/com.sun.tools.javac.comp=ALL-UNNAMED
```

`pom.xml` (the relevant parts):

```xml
<properties>
  <maven.compiler.release>25</maven.compiler.release>
  <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
  <error-prone.version>2.53.0</error-prone.version>
  <nullaway.version>0.14.4</nullaway.version>
</properties>

<dependencies>
  <dependency>
    <groupId>org.jspecify</groupId>
    <artifactId>jspecify</artifactId>
    <version>1.0.1</version>
  </dependency>
</dependencies>

<build>
  <plugins>
    <plugin>
      <groupId>org.apache.maven.plugins</groupId>
      <artifactId>maven-compiler-plugin</artifactId>
      <version>3.16.0</version>
      <configuration>
        <showWarnings>true</showWarnings>
        <compilerArgs>
          <arg>-Xlint:all</arg>
          <arg>-Werror</arg>
          <arg>-XDcompilePolicy=simple</arg>
          <arg>--should-stop=ifError=FLOW</arg>
          <!-- keep on one line (Windows + fork issue google/error-prone#4256) -->
          <arg>-Xplugin:ErrorProne -Xep:NullAway:ERROR -XepOpt:NullAway:OnlyNullMarked=true -XepOpt:NullAway:JSpecifyMode=true -Xep:RequireExplicitNullMarking:ERROR</arg>
        </compilerArgs>
        <annotationProcessorPaths>
          <path>
            <groupId>com.google.errorprone</groupId>
            <artifactId>error_prone_core</artifactId>
            <version>${error-prone.version}</version>
          </path>
          <path>
            <groupId>com.uber.nullaway</groupId>
            <artifactId>nullaway</artifactId>
            <version>${nullaway.version}</version>
          </path>
        </annotationProcessorPaths>
      </configuration>
    </plugin>
    <plugin>
      <groupId>com.diffplug.spotless</groupId>
      <artifactId>spotless-maven-plugin</artifactId>
      <version>3.12.0</version>
      <configuration>
        <java>
          <googleJavaFormat>
            <version>2.0.0</version>
            <style>GOOGLE</style>
          </googleJavaFormat>
        </java>
      </configuration>
      <executions>
        <execution>
          <goals><goal>check</goal></goals>
        </execution>
      </executions>
    </plugin>
  </plugins>
</build>
```

`src/main/java/<each package>/package-info.java`:

```java
@NullMarked
package com.example.app;

import org.jspecify.annotations.NullMarked;
```

Choices to revisit later:

- When the first real annotation processor is added, change `-Xlint:all` to `-Xlint:all,-processing`.
- Make classes `final` by default to avoid `this-escape`. Use `@SuppressWarnings("this-escape")`
  only where you truly need it.
- `-XepOpt:NullAway:JSpecifyExperimental=true` is a cheap opt-in while the codebase is empty. It
  turns on the JDK models from jspecify/jdk, but may bring false positives.
- If the build is ever forked (`<fork>true</fork>`, toolchains), move the `jvm.config` flags into
  `compilerArgs` as `-J--add-exports=...` / `-J--add-opens=...`.
- Use palantir-java-format only after palantir/palantir-java-format#1506 and #1701 ship in a release.
