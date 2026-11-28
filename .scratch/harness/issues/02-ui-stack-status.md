Type: research
Status: resolved
Blocked by: —

# UI stack status

## Question

Is the proposed UI stack (JavaFX 25, AtlantaFX, TestFX) alive and compatible today, and what replaces any part that is not?

- JavaFX 25: what Gluon's "LTS" means (free vs paid updates, duration), Maven artifacts and platform classifiers, javafx-maven-plugin status.
- AtlantaFX: latest release, JavaFX 25 compatibility, maintenance activity.
- TestFX: latest release, maintenance activity, JUnit 5 support, headless runs via Monocle with JavaFX 25 (artifact and version), behaviour in CI on Linux and Windows.
- Alternatives where something is stale (e.g. a maintained TestFX fork, or testing ViewModels without a toolkit).

## Answer

Findings with sources: branch `research/ui-stack-status`, file `research/ui-stack-status.md` (`git show research/ui-stack-status:research/ui-stack-status.md`). A TestFX click-and-type test was run locally on Windows 11 with JDK 25.0.4.1; Linux and macOS were not tested.

- **JavaFX 25: keep.** `org.openjfx:javafx-*:25.0.5.1`. Free updates still reach Maven Central, but Gluon gives no end date for them; Gluon's paid LTS is a separate product.
- **javafx-maven-plugin: drop.** Its last release, 0.0.8, is from 2021 and it looks abandoned. Launch with `exec-maven-plugin` 3.7.0. Packaging is out of scope.
- **AtlantaFX: keep, pinned to 2.1.0.** The latest, 3.0.0, needs JavaFX 27+, and 2.x gets no fixes.
- **TestFX: keep as a thin smoke layer.** `testfx-junit5` 4.0.18 has had no release since 2024-02, but works with JUnit 5. The fx-labs fork (0.5.1, active, one maintainer) is the fallback.
- **Headless on JavaFX 25** relies on `openjfx-monocle` 21.0.2, which uses internal APIs. It passes on 25.0.5, but an update could break it. The built-in headless platform exists only from JavaFX 26 onwards; Gluon plans a backport to the LTS releases, with no date.
- **ViewModels test without a toolkit** using only `javafx-base`. This makes most UI logic testable without TestFX.
- **Open decision:** JavaFX 25 LTS + AtlantaFX 2.1.0 + Monocle, or JavaFX 27 (non-LTS, six-month upgrades) + AtlantaFX 3.0.0 + built-in headless. This becomes the ticket "JavaFX version line".
