Type: research
Status: open
Blocked by: —

# Toolchain on Java 25

## Question

Does the static-analysis and build toolchain work on Java 25 today, and with which versions and configuration?

- Error Prone: latest version, Java 25 support, required `--add-exports`/`.mvn/jvm.config` setup with maven-compiler-plugin.
- NullAway in JSpecify mode: version, flags (`OnlyNullMarked` / `AnnotatedPackages`, `JSpecifyMode`), interplay with `@NullMarked` in `package-info.java`.
- `-Xlint:all -Werror` with Error Prone: known noisy lints on Java 25 (e.g. `-processing`, `this-escape`) that need explicit handling.
- Spotless for Maven: google-java-format vs palantir-java-format on Java 25; which supports Java 25 syntax.
- Maven Wrapper: current version and Maven 3.9.x vs 4.x recommendation for this setup.
