Type: grilling
Status: open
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
