Type: grilling
Status: out of scope
Blocked by: —

# CI specifics

## Question

Decide the CI setup for GitHub Actions, so that the CI workflow can be built as a `task` right after.

- Runners: Linux and Windows (a matrix, or one of them per job), and how the JDK is pinned so it matches Enforcer's `requireJavaVersion` and the local JBR 25.
- Headless JavaFX on Linux: the built-in headless platform (no xvfb, no Monocle, "JavaFX version line") is untested on Linux. Is the first CI run the probe, and what is the fallback if it fails?
- What the job runs: `./mvnw -B -ntp verify` directly or `.claude/scripts/verify.sh`, and how the Maven repository is cached.
- The commit-message check over the PR range: `sh .githooks/commit-msg <file>` once per commit (`fetch-depth: 0`; needs `git`, `sed`, `awk`, `tr`, `wc`; exit 0 pass, 1 rule broken, 2 usage error). Are unsquashed `fixup!`/`squash!`/`amend!` commits rejected in a PR (the hook lets them through locally)?
- The GitHub settings only the human can set (`gh` is not installed): branch protection that requires the `verify` check on `main`, and Dependabot alerts (alerts only, no update PRs: "JavaFX version line"). They become a checklist for the human.

Known so far (from the map's fog): Linux and Windows runners, headless JavaFX in CI. Headless is the JavaFX built-in platform (no xvfb); Linux headless is untested so far. CI also runs `.githooks/commit-msg` on every commit in the PR range ("Gate set"): `sh .githooks/commit-msg <file>` per commit, needs `fetch-depth: 0` and `git`/`sed`/`awk`/`tr`/`wc`; exit 0 pass, 1 rule broken, 2 usage error; whether CI rejects unsquashed `fixup!` commits is open ("commit-msg hook"). The `verify` check stays required on `main` through branch protection (a GitHub setting), and Dependabot alerts are switched on there too. CI never runs `versions:` goals; if it ever does, check the `file:///${projectf.root}/…` `rulesUri` on Linux first ("upgrade-deps skill").

## Answer

Decided with the human on 2026-11-29: **no CI in this effort.** Ruled out of scope, not resolved on the route.

**Why no CI:**
- The repo is developed privately on one local machine and is meant to become a neutral project template.
- The gates already run locally. The Stop hook does not let a session end red, and the `commit-msg` hook checks every commit. CI would run the same build again on code that has already passed it.
- CI closes only two gaps: `git commit --no-verify` and the untested Linux path. The first is a deliberate human act. The second is covered by the one-off Linux check below.
- Costs: a GitHub-only file in a neutral template; action versions to bump, which clashes with "every bump in `/upgrade-deps`" (Dependabot update PRs were already rejected in "JavaFX version line"); branch protection and PR-range checks with no PRs to protect; and a workflow that never ran is worse in a template than none.
- CI returns as a fresh effort when the repo starts taking PRs or the template is handed to others.

**Decisions taken in the grilling:**
- The two claims that CI exists are gone: the `docs/harness.md` row "One verify command" ("for humans and CI") and the comment in `.githooks/commit-msg`.
- **The `--no-verify` gap is accepted:** nothing catches a commit made with `git commit --no-verify` (or `-n`). Agents commit only when asked. A `deny` rule was rejected, because `-n` and `-c core.hooksPath=` slip past it anyway.
- **Linux is checked once, locally,** instead of in CI. macOS is untested.

**Linux check, 2026-11-29:** WSL2 Ubuntu 24.04.4 LTS (kernel 6.18.33.2-microsoft-standard-WSL2), Temurin 25.0.5.1+2 from the Adoptium tar.gz (no `sudo`), git 2.43.0. A fresh `git clone -b harness` on the WSL ext4 disk, with an empty `HOME`, so `~/.m2` was empty too. The probe directory was deleted afterwards.
- **Executable bits survive the clone:** `mvnw`, `.githooks/commit-msg`, `verify.sh` and `guard-shell-writes.sh` are `-rwxr-xr-x`.
- **`./mvnw` fails on a fresh Ubuntu, with a misleading message.** It prints "Failed to validate Maven distribution SHA-256, your Maven distribution might be compromised". The cause: `unzip` is not installed, so the `only-script` wrapper (3.3.4, the latest release) switches `distributionUrl` to `.tar.gz`, then checks it against the `.zip` checksum (upstream MWRAPPER-97). The `.zip` from Maven Central does hash to the pinned `7d69999d…`. Kept the checksum and added a row to `docs/workflow.md` (install `unzip`). Rejected: removing `distributionSha256Sum`, which drops the integrity check, and `distributionType=script`, which adds `maven-wrapper.jar` and its own checksum. For the rest of the check, a probe-only `unzip` stand-in (`python3 -m zipfile`, then `chmod +x` on `bin/*`) was put on `PATH`.
- **`./mvnw -B -ntp verify`, cold:** failed in 8 s on `spotless:check` over `.scratch/harness/issues/16-shell-writes-to-guarded-paths.md` (a trailing space). It fails the same way on Windows: the commit "ask before shell writes to guarded paths" left `./mvnw verify` red on HEAD, and `verify.sh` hid it by formatting first. The cause is a clash in the harness: the Stop hook leaves `.scratch/` out of its tree stamp on purpose ("Claude Code configuration": editing tickets never triggers a build), but Spotless checked `.scratch/**/*.md`. So a ticket edited after the last PASS was never formatted. Fixed by dropping `.scratch/**/*.md` from the Spotless includes in the root `pom.xml`. Rejected: putting `.scratch/` back in the stamp, which would build after every ticket edit. `.scratch/` is deleted at the destination anyway.
- **`.claude/scripts/verify.sh`:** `VERIFY: PASS` in 17 s (it formatted the ticket first). A warm `./mvnw -B -ntp verify` afterwards: `BUILD SUCCESS` in 7 s.
- **Headless JavaFX works on Linux:** with the built-in headless platform, no xvfb and no Monocle, `dev.projectf.ui.AppTest` passes. All 24 tests pass (1 + 1 + 22).
- **`commit-msg` hook:** `validate` set `core.hooksPath=.githooks`. A well-formed message was committed (exit 0), and `Added probe file.` was rejected with the header rule and the template (exit 1).
- **`guard-shell-writes.sh` done-when cases** (piped JSON, `CLAUDE_PROJECT_DIR` set to the clone): `ask` for `echo x >> CLAUDE.md`, `sed -i 's/a/b/' config/checkstyle.xml` and `cp x pom.xml`; nothing for `cat CLAUDE.md`, `git diff pom.xml` and `./mvnw verify`; exit 0 every time.
- Not checked: the Stop hook, which needs a Claude Code session on Linux.
