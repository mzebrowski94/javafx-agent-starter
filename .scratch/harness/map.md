# Map: AI-ready harness for Project-F

## Destination

A repo skeleton where one `verify` command passes green on an empty JavaFX app with every gate active, and `docs/harness.md` lists every practice with a "Where it lives" pointer that exists (checked by `verify`).

## Notes

- **Execution override:** this map carries execution. Once the decisions a slice needs are settled, `task` tickets build it.
- Conversation in Polish; every repo artifact (code, docs, glossary, lint messages, commits) in English.
- Skills: grilling tickets call `grilling` + `domain-modeling`; ticket 03 also `codebase-design`; ticket 05 also `writing-for-agents`.
- Local facts: Java 25 (JBR 25.0.4.1) installed; `mvn` not on PATH (use Maven Wrapper); `gh` not installed.
- Standing decisions from charting:
  - The app is not a game. Rules from `initial-rules.md` are rewritten as generic equivalents; product "pillars" stay an empty placeholder until the app's purpose is known.
  - No FXML. UI is built in Java code and styled with AtlantaFX + CSS. Views bind to ViewModel properties; `Platform.runLater` is allowed in one UI-thread adapter only (rule detail in 03).
  - `initial-rules.md` becomes `docs/harness.md`, a human-facing doc. CLAUDE.md does not point at it. `verify` checks its pointers and fails with an instruction naming the row to fix.
  - Table columns: `Practice | Why | Where it lives | Kind`, where Kind is `build`, `test` or `prose`. Aim for as few `prose` rows as possible.
  - "Code mode" folds into "reusable scripts in `.claude/scripts/`"; it is not a separate practice.
  - No session journal. Continuity comes from contract-shaped commit messages, the failure table in `docs/workflow.md`, the handover prompt, and a short "Role" section in CLAUDE.md.
  - `.scratch/` is tracked in git and deleted when this effort reaches its destination.
  - Commit format: the "Final message" section of `CLAUDE.md` is the only copy; the `commit-msg` hook enforces it. Predecessors' decisions: `git log --format='%h %s%n%(trailers:key=Decision,valueonly)'`.

## Decisions so far

<!-- one line per resolved ticket: [title](issues/NN-slug.md): gist -->

- [Toolchain on Java 25](issues/01-toolchain-on-java-25.md): Error Prone 2.53.0, NullAway 0.14.4 (JSpecify, OnlyNullMarked), google-java-format 2.0.0 via Spotless and Maven 3.10.2 via the wrapper all work on JDK 25. Palantir is out. Every package needs its own `package-info.java`.
- [UI stack status](issues/02-ui-stack-status.md): JavaFX 25, AtlantaFX and TestFX are all usable. Drop javafx-maven-plugin for exec-maven-plugin. Headless testing on JavaFX 25 rests on a fragile Monocle build; picking a line is open in "JavaFX version line".
- [Module and package architecture](issues/03-module-and-package-architecture.md): Maven 3.10.2 (not Maven 4); modules `core` (no JavaFX), `viewmodel` (`javafx-base` only), `ui`, test-only `architecture`; no JPMS; ArchUnit fences: cross-package dependencies only on interfaces/records/enums/exceptions; a narrow rule for what counts as configuration.
- [JavaFX version line](issues/07-javafx-version-line.md): JavaFX 27 + AtlantaFX 3.0.0 + built-in headless (no Monocle), heading for 29 LTS; upstream TestFX 4.0.18 for one smoke test only; every version bump happens in a human-started `/upgrade-deps` session (`verify` stays offline, Dependabot alerts only).
- [Gate set](issues/04-gate-set.md): `verify` is `./mvnw verify` alone; javac/Error Prone/NullAway, ArchUnit, Checkstyle 14.4.0 (no PMD), Enforcer, Spotless; comments only as `///` on ports; no suppressions, no Mockito, no size limits except nesting; config binding deferred to an ADR until the first key; `commit-msg` hook installed by the build.
- [Agent context docs](issues/05-agent-context-docs.md): root `CLAUDE.md` only (Role, Modules, Scope, Done, Final message, Read it when; ≤6000 chars, checked by a test in `architecture`); final message is the commit message plus `Next:`, only when there is a diff; `GLOSSARY.md` domain-only, starts empty; `docs/workflow.md` holds the failure protocol and a `Last hit` table pruned in `/upgrade-deps`.
- [Maven skeleton and compiler gates](issues/08-maven-skeleton-and-compiler-gates.md): `./mvnw verify` is green on Windows (cold ~10 s, warm ~6 s); 74 curated Error Prone checks in `config/errorprone.cfg`; Spotless runs per module; `dependencyConvergence` includes test scope; `-q` cuts a failing round to ~250–700 tokens but hides javac lint warnings.
- [ArchUnit rules](issues/09-archunit-rules.md): 18 rules in four classes grouped by practice (fences, UI, anti-slop, tests), not one per module; main and test code told apart by class-file location; fences apply to main code only; `subscribe`, `TimeUnit.sleep` and `OptionalInt`/`Long`/`Double` also banned; one violation costs ~660 tokens with `-q`.
- [Claude Code configuration](issues/06-claude-code-configuration.md): agents verify through `.claude/scripts/verify.sh` (formats, then filtered `./mvnw verify`) and a Stop hook enforces it when the tree changed; no format-on-edit hook and no fast subset; `ask` rules guard `CLAUDE.md` and the gate configs; one human-only skill, `/upgrade-deps`.
- [Claude Code settings and verify hook](issues/13-claude-code-settings-and-verify-hook.md): `verify.sh` cuts a failing round to ~90–150 tokens with file and line (javac lint text included), and Spotless never fails a round; the Stop hook builds only when the tree outside `.scratch/` differs from the last PASS stamp; ask rules are `Edit(...)` only, since `Write(path)` rules match nothing; prompts were confirmed live.
- [Agent docs](issues/12-agent-docs.md): `CLAUDE.md` and `docs/workflow.md` copied verbatim from the drafts, `GLOSSARY.md` with an empty `## Language`; `ClaudeMdBudgetTest` fails `verify` past 6000 characters (CR not counted) and finds the repo root by walking up to `.mvn`.
- [commit-msg hook](issues/10-commit-msg-hook.md): `.githooks/commit-msg` (POSIX sh, 100755, LF) checks the message as git will commit it; one-line rejection naming the rule, quoting the line, then the template; git-generated `Merge`/`Revert`/`fixup!`/`squash!`/`amend!` pass; installed by the `install-git-hooks` exec execution in root `validate`; type and scope sets are copied from `CLAUDE.md`, so a new module means editing both.
- [upgrade-deps skill](issues/14-upgrade-deps-skill.md): `versions-maven-plugin` 2.25.3 in `pluginManagement` only (no execution, so `verify` stays offline), rules wired via `rulesUri`; `dependency-updates.sh` prints one classified line per update, with Error Prone, NullAway and google-java-format linked to their properties by hand; `/upgrade-deps` is human-only (`disable-model-invocation`); first run lists Checkstyle 14.5.0 [minor] and JavaFX 27.0.1.1 [patch].
- [harness.md, pointer check and config ADR](issues/11-harness-doc-pointer-check-and-config-adr.md): `docs/harness.md` has 40 rows (14 `build`, 8 `test`, 18 `prose`), `initial-rules.md` is gone; `HarnessDocPointersTest` fails `verify` naming the row on a bad cell count, Kind, case-exact path or `#heading`; the root lookup is `RepositoryRoot`; `docs/adr/0001-config-binding.md` defers the binder to the first key.
- [Shell writes to guarded paths](issues/16-shell-writes-to-guarded-paths.md): `PreToolUse` hook `.claude/hooks/guard-shell-writes.sh` (now `guard-writes.sh`, see "Guards inside agent worktrees") reads the `Edit(/…)` ask rules from `.claude/settings.json` and answers `ask` when a redirection, `tee`/`rm`/`mv`/`cp` destination, `sed -i` or `git checkout|restore` writes a guarded path; silent when unparseable; ~3–4 ms; knowingly misses `eval`, `bash -c`, interpreters, PowerShell; ask rules do not fire for writes inside agent worktrees.
- [Stop hook on committed trees](issues/17-stop-hook-on-committed-trees.md): the stamp is `git write-tree` over a copy of the index (untracked files in, `.scratch/` out), so committing verified work keeps it and any other change rebuilds; the "no diff, skip" shortcut is gone (supersedes that part of "Claude Code settings and verify hook"); no stamp means one build; the no-build path stays ~0.2 s.
- [Guards inside agent worktrees](issues/18-guards-inside-agent-worktrees.md): hook renamed `.claude/hooks/guard-writes.sh`, matcher `Bash|Edit|Write|NotebookEdit`; a path under `.claude/worktrees/<name>/` is matched against the ask rules with that prefix stripped; file tools ask only for worktree paths (the Edit rules cover the main checkout); `PreToolUse` fires for subagents, whose `cwd` follows the worktree while `$CLAUDE_PROJECT_DIR` stays at the main checkout; the 119-case table lives in the ticket.

## Not yet specified

- **Seeding the failure-mode table.** Rows come only from failures actually hit while building, so this is revisited during execution. First row (2026-11-29): `mvnw` on Linux without `unzip`, from the Linux check in "CI specifics". The `README.md`-modified-with-empty-diff seen in agent worktrees is an artifact of this effort: worktrees were branched from `main`, which has no `.gitattributes`, so `core.autocrlf=true` checked files out as CRLF and a reset to `harness` left them; it disappears once `harness` lands on `main`.

## Out of scope

- The app's purpose and any domain logic.
- Backend technologies (persistence, networking, etc.).
- Packaging and installers (jlink, jpackage).
- [CI specifics](issues/15-ci-specifics.md): no CI (GitHub Actions) while the repo is developed privately on one machine; the gates run locally, and Linux was checked once in WSL instead. Returns as a fresh effort when the repo takes PRs or the template is shared.
