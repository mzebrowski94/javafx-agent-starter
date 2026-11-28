# UI stack status: JavaFX 25, AtlantaFX, TestFX

Ticket: `.scratch/harness/issues/02-ui-stack-status.md`. Researched 2026-11-28.

**Question:** Is the proposed UI stack (JavaFX 25, AtlantaFX, TestFX) maintained and compatible today, and what replaces any part that is not?

**Short answer:** JavaFX 25 is maintained and still gets free updates. The other two parts each have a version problem:

- **AtlantaFX:** the latest release, 3.0.0, requires JavaFX 27, so a JavaFX 25 project has to stay on AtlantaFX 2.1.0.
- **TestFX:** it still works, but nobody has released anything since February 2024.
- **Headless testing:** on JavaFX 25 the only option is the last Monocle build (made for JavaFX 21). JavaFX's built-in headless mode starts at JavaFX 26.

A local smoke test passed on Windows for both combinations: JavaFX 25.0.5 with TestFX 4.0.18 and Monocle 21.0.2, and JavaFX 26.0.2 with TestFX 4.0.18 and the built-in headless mode. See [Local verification](#local-verification).

## 1. JavaFX 25

### Releases and Gluon's "LTS"

| Version | Published on Maven Central | Source |
|---|---|---|
| 25 (GA) | Sep 2025 | Gluon roadmap table [G1] |
| 25.0.1 | 2025-10-21 | Maven Central `Last-Modified` [M1] |
| 25.0.2 | 2026-01-20 | [M1] |
| 25.0.3 | 2026-04-21 | [M1] |
| 25.0.4 | 2026-07-21 | [M1] |
| 25.0.5 | 2026-10-20 | [M1] |
| 25.0.5.1 | 2026-11-17 (latest) | [M1], [G1] |

Gluon's roadmap page [G1], read 2026-11-28:

- **LTS releases:** 17, 21 and 25 are the LTS releases. 26 (Mar 2026) and 27 (Sep 2026) are not. 28 is in early access, with general availability (GA) planned for Mar 2027.
- **Minimum JDK:** JavaFX 25 needs JDK 23+. JavaFX 26 needs JDK 24+. JavaFX 27 and 28 need JDK 25+.
- **Advice:** Gluon recommends "the latest release ... or the latest patch of an active LTS release (17, 21, or 25)".
- **17 LTS:** the table lists it as "until Oct 2026", and its last update is 17.0.21 (Oct 2026).

**What "LTS" means: free and paid**

- **Free:** Gluon publishes signed builds for every platform, following the OpenJFX release cadence [G1].
  - In practice, LTS update releases keep coming to Maven Central for free, years after GA:
    - 17.0.18 to 17.0.21 came out Jan to Oct 2026, about 5 years after 17 GA (Sep 2021).
    - 21.0.13.1 came out 2026-11-17 [M1].
  - Free JavaFX 25 updates therefore look likely for several years. Gluon publishes no end date for them.
- **Paid** ("JavaFX Long Term Support", [G2]): every plan includes "certified LTS builds and guaranteed security patches" and contractual backports ("Backport essential security fixes across all LTS versions and supported platforms").
  - Supporter: €1,200/year.
  - Premium: €5,000/year.
  - Enterprise: custom price.
  - Neither page states how many years a paid LTS line is supported.
- **Oracle** (second-hand, low confidence): JavaFX is back in Oracle's commercial offering as part of the "Java Verified Portfolio". Web-search excerpts of Oracle's pages say:
  - Commercial JavaFX 25 support runs until Sep 2030.
  - JavaFX 25 GA binaries are under the NFTC (Oracle's no-fee licence). Later Oracle updates are under the OTN licence, which requires a fee for production use.
  - Oracle's pages returned HTTP 403 to the fetch tool, so these points are not verified first-hand. They concern Oracle's own builds, not the `org.openjfx` artifacts on Maven Central.

### Maven artifacts and platform classifiers

- **Artifacts:** `org.openjfx:javafx-{base,graphics,controls,fxml,media,swing,web}`, version 25.0.5 (or 25.0.5.1).
  - There are also `jdk-jsobject`, `jfx-incubator-input` and `jfx-incubator-richtext` [M2].
- **Classifiers:** the parent POM `org.openjfx:javafx:25.0.5` detects the OS and CPU and sets `${javafx.platform}`. Every module then depends on its platform-specific JAR through `<classifier>${javafx.platform}</classifier>` [M3].
- **Classifiers declared:** `linux`, `linux-aarch64`, `mac`, `mac-aarch64`, `win`, `win-x86`, and `*-monocle` variants of these.
- **Classifiers actually published for 25.0.5:** only `linux`, `linux-aarch64`, `mac`, `mac-aarch64` and `win` [M4]. The same five are published for 21.0.13, 26.0.2 and 27.0.1. No `-monocle` or `win-x86` JARs exist.
- **Consequence:** Maven fetches the JARs for the machine running the build. A single cross-platform fat JAR needs every classifier declared explicitly, or the build has to run on each OS.
- **Notes from the 25 highlights page** [O1]:
  - Linux needs GTK 3.20+.
  - The `--sun-misc-unsafe-memory-access=allow` flag is no longer needed.
  - On JDK 25 the runtime still prints a native-access warning. Add `--enable-native-access=javafx.graphics` on the module path, or `ALL-UNNAMED` on the classpath. The warning was observed in the local run (see [Local verification](#local-verification)); the flag itself was not tried.

### javafx-maven-plugin

- **Latest release:** `org.openjfx:javafx-maven-plugin:0.0.8`, published 2021-10-05 [M5].
- **Repository activity** [GH1]:
  - Last push 2023-08-15; 87 open issues.
  - Issue #191, "Is this project dead?" (2026-07-13), has no reply.
  - Other open issues: `compress` jlink values are deprecated (2025-12-20); `javafx:run` picks the wrong Java runtime (2025-07-16); `jdk.jsobject` and `jfx.incubator.*` modules are missing from the module path (2026-05-20).
- **Status:** the plugin is not archived and still works for `javafx:run` and `javafx:jlink`. In practice it is unmaintained.
- **Replacements, all maintained:**
  - Running the app: `org.codehaus.mojo:exec-maven-plugin:3.7.0` (2026-11-09).
  - Runtime images: `org.apache.maven.plugins:maven-jlink-plugin:3.3.0` (2026-03-12) [M6].
  - Installers: `org.panteleyev:jpackage-maven-plugin:1.8.0` (2026-06-27) [M6].

## 2. AtlantaFX

| | |
|---|---|
| Latest release | **3.0.0**, 2026-09-24 (GitHub release and Maven Central) [GH2], [M7] |
| Previous | 2.1.0, 2025-07-11; 2.0.1, 2023-06-17 [GH2] |
| 3.0.0 requirements | "**Java 25+ and JavaFX 27+**" (README) [GH3]. The release notes say "Java version bump to 25", "JavaFX version bump to 27" [GH2]. The parent POM sets `java.version=25` and `openjfx.version=27` [M7]. |
| 2.1.0 requirements | README at tag v2.1.0: "JavaFX 17+". Built against Java 21 and JavaFX 22 [GH2], [GH3] |
| Activity | Last push 2026-09-28; 19 open issues; 1,475 stars. Issues are being triaged in Nov 2026 (e.g. a CheckBox hover bug, 2026-11-09) [GH1] |

**Compatibility with JavaFX 25:**

- **3.0.0:** not supported, because the README says JavaFX 27+. Its new features build on newer JavaFX: the CSD decorations module uses the JDK-8356115 title-bar work, and the release includes "JLink and JavaFX 27 fixes".
- **2.1.0:** supported (it needs JavaFX 17+).
- **Known gap in 2.1.0:** the TableView scrollbar thumb can shrink to about 1 px with large datasets (issue #171). The maintainer called it "a JavaFX regression" and fixed it in the 3.x line (commit 541a71b, 2026-08-18) [GH4]. A JavaFX 25 project on 2.1.0 does not get that fix. The workaround is a minimum `visibleAmount` listener (in the issue).
- **No maintenance branch:** nothing shows a 2.x branch. Expect no further 2.x releases.

## 3. TestFX

| | |
|---|---|
| Latest release | **4.0.18**: `org.testfx:testfx-core`, `testfx-junit5`, `testfx-junit`. Published 2024-02-11 on Maven Central [M8]. The last GitHub "release" object is v4.0.17 (2023-08-17) [GH1] |
| Activity | Last push 2024-02-12; 160 open issues. New issues keep arriving (latest 2026-10-15) and none has a maintainer reply [GH1]. A user in #819 (2026-03-19) calls it "basically on minimal life support" [GH5] |
| JUnit 5 | `testfx-junit5` provides `@ExtendWith(ApplicationExtension.class)`, `@Start` and an injected `FxRobot` (README) [GH6]. Its POM declares no JUnit dependency, so you bring your own Jupiter. It ran fine on the **JUnit 6.1.3** platform in the local run. One trap: TestFX 4.0.18 pulls AssertJ 3.13.2 and Hamcrest 2.1 at `runtime` scope [M8] (issues #805, #809) |
| Headless | Uses Monocle: `-Dtestfx.robot=glass -Dtestfx.headless=true -Dprism.order=sw -Djava.awt.headless=true` (README CI examples) [GH6] |

### Headless with JavaFX 25: Monocle

- **Monocle's last release:** `org.testfx:openjfx-monocle:21.0.2`, published 2024-02-11 [M9].
  - The README labels it "For OpenJFX 21". The JAR manifest says it was built with JDK 21.0.2.
  - There is no Monocle build for 22 to 25. Issue #109, "Could we get a build for 23?" (2024-12-07), has no answer [GH7].
- **Monocle is not inside JavaFX 25:**
  - The `javafx-graphics-25.0.5-linux.jar` contains no `com/sun/glass/ui/monocle` classes [M4].
  - OpenJFX does not publish the `-monocle` classifiers either (see the classifier list above).
- **Result:** for JavaFX 25, the only ready-made headless option is the old `openjfx-monocle:21.0.2` JAR, running against a newer toolkit than it was built for.
  - It worked in the local smoke test (click and type on JavaFX 25.0.5).
  - Because it relies on internal `com.sun.glass` APIs, it can break in any 25.0.x update without warning.

### Headless from JavaFX 26: the built-in Headless platform

- **What it is:** JDK-8324941, "Headless platform for JavaFX", resolved 2025-07-28 with fix version **jfx26** [J1]. The lowercase `-Dglass.platform=headless` alias came with JDK-8364687, also jfx26 [J1].
- **How to use it:** pure Java, inside `javafx.graphics`, no extra dependency. Enable it with `-Dglass.platform=Headless -Dprism.order=sw` [G3], [GH5].
  - Confirmed present in `javafx-graphics-26.0.2-linux.jar`: 17 `com/sun/glass/ui/headless` classes. Absent from 25.0.5 [M4].
- **Backport to 25 LTS:** Gluon "plan[s] to backport the feature to previous long-term support (LTS) releases once available in 26" (post of 2025-08-01) [G3].
  - As of 25.0.5 it has not landed in the public builds.
  - It may come in a later 25.0.x, or only in Gluon's paid LTS builds. Unknown.
- **Limitations:**
  - The screen size is fixed at 1000x1000. JDK-8364201, "Configuration for headless platform", is still Open with fix version "tbd" [J1].
  - Drag-and-drop through the headless clipboard throws `UnsupportedOperationException` (reported in #819 on 27-ea) [GH5].
  - Several users report TestFX test suites running fine on JavaFX 26 headless without Monocle (#803, #819, Mar to Apr 2026) [GH5].
- **TestFX side:** TestFX needs no code change. Do **not** set `testfx.headless=true` (that switches TestFX to Monocle). Set `-Dglass.platform=Headless` and `-Dtestfx.robot=glass` instead (#819). Verified locally.

### CI on Linux and Windows

- **Linux:**
  - Headed tests need an X server: `xvfb-run` per the TestFX README; the fx-labs fork runs `xwfb-run` with weston in GitLab CI [GH6], [F1].
  - The fork warns that under Wayland/XWayland, input events may be ignored and screen-sharing pop-ups may appear [F1].
  - Monocle or Headless removes the need for any display server.
- **Windows:**
  - The local headless runs (Monocle on 25 and Headless on 26) on Windows 11 with JDK 25.0.4.1 needed no display at all. So headless CI on any Windows runner works.
  - Headed TestFX on hosted Windows runners needs an interactive desktop session. TestFX documents only legacy Appveyor settings for that (HiDPI: `-Dtestfx.robot=awt -Dtestfx.awt.scale=true -Dglass.win.uiScale=200%`) [GH6]. Not verified against current GitHub Actions runners.
- **Recommendation for CI:** run headless on every OS. Keep headed runs for local debugging only.

## 4. Alternatives

- **fx-labs TestFX fork:**
  - Coordinates: `io.gitlab.fx-labs:testfx-junit` and `io.gitlab.fx-labs:testfx-assertj`, version **0.5.1**, published 2026-11-07 on Maven Central [M10], [F1].
  - Activity: GitLab project created 2025-11-02, last activity 2026-11-28; 7 releases since Dec 2025.
  - Requirements: Java 25 (`maven.compiler.release=25`). Built against JavaFX 25.0.5 and JUnit 6.1.3 [F1].
  - Licence: EUPL, like upstream.
  - Changes: smaller API, JUnit 4 and Hamcrest removed, AssertJ moved to its own module, no AWT robot, new `@TestFxApplication` extension.
  - Headless: **it has no headless mode of its own** and relies on xvfb/xwfb or the JavaFX 26+ Headless platform. The maintainer has tested Headless on 26 and 27-ea [GH5].
  - Risk: a single maintainer and 1 star. It already fixes TestFX bugs upstream ignores, such as the implicit-exit hang (#820) [GH5].
- **Testing ViewModels without the toolkit:**
  - `javafx.beans` and `javafx.collections` (module `javafx.base`) work without starting the FX toolkit.
  - Verified locally: properties, bindings and an `ObservableList` listener on the `main` thread, with only `javafx-base-25.0.5-win.jar` on the classpath and no `Platform.startup`.
  - If ViewModels only expose properties and receive their effects through ports, most UI logic can be tested with plain JUnit, AssertJ and Mockito.
  - TestFX is then only needed for a thin layer of smoke tests (wiring, FXML loading, CSS).
- **Ruled out:**
  - Waiting for a Monocle 25 build: no activity on it since 2024.
  - The `javafx-graphics` `-monocle` classifier: declared in the POM but never published.

## Local verification

- **Setup:** Windows 11, JBR/OpenJDK 25.0.4.1, JUnit Platform Console Standalone 6.1.3. All JARs from Maven Central, everything on the classpath.
- **Test:** one TestFX JUnit 5 test that clicks a button and types into a text field. Run on 2026-11-28.

| JavaFX | Headless mechanism | Flags | Result |
|---|---|---|---|
| 25.0.5 (`win`) | `openjfx-monocle:21.0.2` | `-Dtestfx.robot=glass -Dtestfx.headless=true -Dglass.platform=Monocle -Dmonocle.platform=Headless -Dprism.order=sw -Djava.awt.headless=true` | Passed (`glass.platform=Monocle`, `javafx.runtime.version=25.0.5+1`) |
| 26.0.2 (`win`) | built-in Headless | `-Dtestfx.robot=glass -Dglass.platform=Headless -Dprism.order=sw -Djava.awt.headless=true` | Passed (`glass.platform=Headless`, `26.0.2+3`) |

Not tested: Linux, macOS, modular (module-path) setup, screenshot capture, drag-and-drop, AtlantaFX with TestFX.

## Recommendation

| Component | Verdict | Coordinates | Risk |
|---|---|---|---|
| JavaFX 25 LTS | **Keep** | `org.openjfx:javafx-controls:25.0.5.1` (plus `-fxml` etc.), classifier picked by the parent POM | Free updates are not contractually guaranteed, though 17 got them for about 5 years. Gluon's paid LTS (€1.2k–5k/yr) is the fallback. No built-in headless until a backport arrives |
| javafx-maven-plugin | **Replace** (or tolerate for `run` only) | `org.codehaus.mojo:exec-maven-plugin:3.7.0`, `org.apache.maven.plugins:maven-jlink-plugin:3.3.0`, `org.panteleyev:jpackage-maven-plugin:1.8.0` | Plugin 0.0.8 is from 2021 and has open JDK 21+/25 issues |
| AtlantaFX | **Keep, pinned to 2.1.0** | `io.github.mkpaz:atlantafx-base:2.1.0` | 3.0.0 needs JavaFX 27. 2.x gets no fixes (e.g. scrollbar thumb, #171). Moving to 3.x means leaving JavaFX 25 LTS |
| TestFX | **Keep for now, as a thin smoke-test layer** | `org.testfx:testfx-junit5:4.0.18` (test). Declare `org.assertj:assertj-core` yourself | Upstream has had no release since 2024-02. Fallback: `io.gitlab.fx-labs:testfx-junit:0.5.1` + `testfx-assertj:0.5.1` (one maintainer) |
| Headless runner (JavaFX 25) | **Keep, as a stopgap** | `org.testfx:openjfx-monocle:21.0.2` (test) | Built for JavaFX 21 on internal APIs; works on 25.0.5 today and may break in any update. Switch to `-Dglass.platform=Headless` once it reaches 25.x or the project moves off 25 |
| ViewModel tests | **Add** | `javafx-base` only, plus JUnit 6.1.3 / AssertJ | None. This keeps most tests independent of the toolkit and of TestFX |

**The decision to make:** stay on JavaFX 25 LTS with AtlantaFX 2.1.0 and Monocle 21.0.2, or move to JavaFX 27 with AtlantaFX 3.0.0 and the built-in Headless platform.

- JavaFX 27 needs JDK 25, which the project already uses.
- It is not an LTS, so the project would have to upgrade every six months: 28 in Mar 2027, and the next LTS (29) presumably in Sep 2027.
- It removes both stale dependencies at once.

## Sources

- [G1] Gluon, JavaFX product and roadmap page: https://gluonhq.com/products/javafx/ (read 2026-11-28)
- [G2] Gluon, JavaFX Long Term Support: https://gluonhq.com/services/javafx-support/ (read 2026-11-28)
- [G3] Gluon blog, "Introducing the Headless Platform for JavaFX", 2025-08-01: https://gluonhq.com/introducing-the-headless-platform-for-javafx/
- [O1] OpenJFX, JavaFX 25 highlights: https://openjfx.io/highlights/25/
- [J1] OpenJDK JIRA: https://bugs.openjdk.org/browse/JDK-8324941, https://bugs.openjdk.org/browse/JDK-8364687, https://bugs.openjdk.org/browse/JDK-8364201 (REST API, read 2026-11-28)
- [M1] Maven Central, `org/openjfx/javafx-controls/maven-metadata.xml` and per-version POM `Last-Modified` headers: https://repo1.maven.org/maven2/org/openjfx/javafx-controls/
- [M2] Maven Central, `org/openjfx/` directory listing: https://repo1.maven.org/maven2/org/openjfx/
- [M3] Maven Central, parent POM: https://repo1.maven.org/maven2/org/openjfx/javafx/25.0.5/javafx-25.0.5.pom
- [M4] Maven Central, `javafx-graphics` 21.0.13 / 25.0.5 / 26.0.2 / 27.0.1 listings and JAR contents: https://repo1.maven.org/maven2/org/openjfx/javafx-graphics/
- [M5] Maven Central, `org/openjfx/javafx-maven-plugin/`: https://repo1.maven.org/maven2/org/openjfx/javafx-maven-plugin/
- [M6] Maven Central metadata: `org/codehaus/mojo/exec-maven-plugin`, `org/apache/maven/plugins/maven-jlink-plugin`, `org/panteleyev/jpackage-maven-plugin`, `org/junit/junit-bom`
- [M7] Maven Central, `io/github/mkpaz/atlantafx-base/` and `atlantafx-parent-3.0.0.pom`: https://repo1.maven.org/maven2/io/github/mkpaz/
- [M8] Maven Central, `org/testfx/testfx-core/`, `testfx-junit5/` (POM 4.0.18): https://repo1.maven.org/maven2/org/testfx/
- [M9] Maven Central, `org/testfx/openjfx-monocle/`: https://repo1.maven.org/maven2/org/testfx/openjfx-monocle/
- [M10] Maven Central, `io/gitlab/fx-labs/` (`testfx-junit`, `testfx-assertj`, `testfx-core`, `testfx-api`): https://repo1.maven.org/maven2/io/gitlab/fx-labs/
- [GH1] GitHub REST API (repo, releases, commits, issues), read 2026-11-28: `mkpaz/atlantafx`, `TestFX/TestFX`, `TestFX/Monocle`, `openjfx/javafx-maven-plugin`
- [GH2] AtlantaFX releases v3.0.0 and v2.1.0: https://github.com/mkpaz/atlantafx/releases
- [GH3] AtlantaFX README (master and tag v2.1.0): https://github.com/mkpaz/atlantafx
- [GH4] AtlantaFX issue #171: https://github.com/mkpaz/atlantafx/issues/171
- [GH5] TestFX issues #803, #819, #820: https://github.com/TestFX/TestFX/issues/819
- [GH6] TestFX README: https://github.com/TestFX/TestFX
- [GH7] Monocle issue #109: https://github.com/TestFX/Monocle/issues/109
- [F1] fx-labs TestFX fork, README.adoc, pom.xml, .gitlab-ci.yml and releases (GitLab API): https://gitlab.com/fx-labs/TestFX
