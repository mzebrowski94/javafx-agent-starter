Type: research
Status: resolved
Blocked by: —

# Toolchain on Java 25

## Question

Does the static-analysis and build toolchain work on Java 25 today, and with which versions and configuration?

- Error Prone: latest version, Java 25 support, required `--add-exports`/`.mvn/jvm.config` setup with maven-compiler-plugin.
- NullAway in JSpecify mode: version, flags (`OnlyNullMarked` / `AnnotatedPackages`, `JSpecifyMode`), interplay with `@NullMarked` in `package-info.java`.
- `-Xlint:all -Werror` with Error Prone: known noisy lints on Java 25 (e.g. `-processing`, `this-escape`) that need explicit handling.
- Spotless for Maven: google-java-format vs palantir-java-format on Java 25; which supports Java 25 syntax.
- Maven Wrapper: current version and Maven 3.9.x vs 4.x recommendation for this setup.

## Answer

Findings with sources and a ready-to-use pom.xml, `.mvn/jvm.config` and `package-info.java`: branch `research/toolchain-on-java-25`, file `research/toolchain-on-java-25.md` (`git show research/toolchain-on-java-25:research/toolchain-on-java-25.md`). Verified with a real build on JDK 25.0.4 (JBR) and Maven 3.10.2.

- **Error Prone 2.53.0** works on JDK 25. In-process javac needs the 8 `--add-exports` and 2 `--add-opens` lines from its docs in `.mvn/jvm.config`.
- **NullAway 0.14.4 + JSpecify 1.0.1:** `-Xep:NullAway:ERROR -XepOpt:NullAway:OnlyNullMarked=true -XepOpt:NullAway:JSpecifyMode=true`.
- **`@NullMarked` does not cover subpackages,** so every package needs its own `package-info.java`. `-Xep:RequireExplicitNullMarking:ERROR` fails the build when one is missing.
- **`-Werror` turns Error Prone warnings into failures.** `this-escape` fires, so classes should be final or the lint suppressed; `-processing` is needed once a real annotation processor is added. `dangling-doc-comments` fires on unattached `///` comments.
- **Formatter: google-java-format 2.0.0 via Spotless 3.12.0** (`<cleanup>false</cleanup>` disables its new default cleanup pass). palantir-java-format cannot parse Java 25 syntax yet, which rules it out.
- **Maven 3.10.2 via Maven Wrapper 3.3.4 (`only-script`) and maven-compiler-plugin 3.16.0.** Maven 3.10 no longer pins plugin versions in the Super POM, so every plugin must be pinned. Maven 4 is still a release candidate.
- No blockers.
