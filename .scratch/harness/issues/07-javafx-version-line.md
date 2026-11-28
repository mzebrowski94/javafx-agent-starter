Type: grilling
Status: resolved
Blocked by: 02

# JavaFX version line

## Question

Which JavaFX line does the project follow, given what "UI stack status" found?

- **(a)** JavaFX 25 (LTS, free updates without an end date) + AtlantaFX 2.1.0 (frozen) + Monocle 21.0.2 for headless (internal APIs, fragile).
- **(b)** JavaFX 27 (non-LTS, six-month upgrades) + AtlantaFX 3.0.0 + the built-in headless platform.
- How much UI testing goes through TestFX at all, versus toolkit-free ViewModel tests on `javafx-base`. A thin TestFX layer shrinks the Monocle risk in (a).
- What upgrade cadence the harness supports (e.g. a dependency-update check in `verify` or CI).

## Answer

Settled in a grilling session on 2026-11-28, from the findings of "UI stack status".

**Line: JavaFX 27** (`org.openjfx:javafx-*:27.0.1`), **AtlantaFX 3.0.0** (`io.github.mkpaz:atlantafx-base:3.0.0`), and the **built-in headless platform**. No Monocle.
- JavaFX 25 LTS would have kept two stale dependencies: AtlantaFX 2.1.0 is frozen and misses fixes such as the scrollbar thumb (#171), and Monocle 21.0.2 relies on internal `com.sun.glass` APIs, so any 25.0.x update could turn `verify` red without a change in our code.
- The project is empty, has no users and ships no packages, so upgrading every six months is cheap.
- Path: 27, then 28 (Mar 2027), then 29, which is presumably the next LTS (Sep 2027, following 17/21/25). Once on 29, the project stays on the LTS line.
- Headless test flags: `-Dglass.platform=Headless -Dprism.order=sw -Dtestfx.robot=glass -Djava.awt.headless=true`. Do not set `testfx.headless=true`, which switches TestFX to Monocle. The headless screen is fixed at 1000x1000, and drag-and-drop is unsupported.
- Linux CI needs no xvfb. Headless on Linux is still untested.
- JavaFX 26 was ruled out: it is not an LTS either, is older than 27, and cannot run AtlantaFX 3.

**TestFX: upstream `org.testfx:testfx-junit5:4.0.18`** (test scope).
- Declare `org.assertj:assertj-core` explicitly, because TestFX pulls AssertJ 3.13.2 and Hamcrest 2.1 at runtime scope.
- Fallback: the fx-labs fork (`io.gitlab.fx-labs:testfx-junit:0.5.1` + `testfx-assertj`). It is active, but has one maintainer and a different API. Because the TestFX layer is thin, switching later touches only a few files.

**Minimal tests:**
- The skeleton has exactly **one TestFX smoke test** in `ui`: the app starts headless, the main view shows, and the AtlantaFX theme is applied.
- A further TestFX test is written only when a View's wiring cannot be checked any other way.
- **ViewModel tests** run toolkit-free in `viewmodel` (only `javafx-base`, see "Module and package architecture"). They test externally visible behaviour, not getters or one-to-one bindings. How to state this as a checkable rule is left to "Gate set".

**Upgrades never burden day-to-day agent work:**
- `verify` stays offline and deterministic. It has no dependency-update check.
- CLAUDE.md says nothing about versions.
- Every version bump, patch or major, happens only in a dedicated **`/upgrade-deps`** session that the human starts, roughly twice a year after each JavaFX GA (March and September). The command:
  1. generates the list of available updates on demand, using a pinned `versions-maven-plugin` (`display-dependency-updates`, `display-plugin-updates`, `display-property-updates`), marked patch, minor, major or "new JavaFX line";
  2. lets the human pick what to bump;
  3. bumps only that, runs `verify`, and commits with `Decision:` trailers.
- The command itself is defined in "Claude Code configuration".
- Dependabot **version updates are off**, so it opens no PRs. Only **Dependabot alerts** (security) are enabled. They are a GitHub repository setting that emails the owner and touches neither the repo nor the agents.
- Rejected: auto-merged Dependabot PRs (the human wants to choose every bump), and a monthly report file written by a scheduled workflow (bot commits, the list is stale by the time of the session, and agents might read it into context).

**Known risk, decided later:** Gluon lists JDK 25+ for JavaFX 27 and 28, but gives no minimum for 29. If 29 needs a newer JDK, the choice is to bump the JDK with it or to stay on 28 without updates. The `/upgrade-deps` session decides this around the JavaFX 29 early-access builds (spring 2027).
