# Harness

The practices this repo runs on when agents write the code, and the file that carries each one. This doc is for the human owner. Agents read `CLAUDE.md`, which does not point here.

Kind says how a practice holds:

- `build`: a build step, tool config, git hook or Claude Code setting stops the work when the practice is broken.
- `test`: a JUnit test that `verify` runs fails, ArchUnit rules included. A row with any test pointer is `test`.
- `prose`: written guidance only; nothing fails.

"Where it lives" names repo-relative paths in backticks, optionally `file.md#heading`. `verify` fails when a path or heading does not exist, or a Kind is not one of the three (`architecture/src/test/java/dev/projectf/architecture/HarnessDocPointersTest.java`). To retire a practice, delete its row.

## Context: what the agent knows

| Practice | Why | Where it lives | Kind |
|---|---|---|---|
| A thin always-on file | Rules that are always loaded are always paid for, and a short file keeps the important lines from drowning. `CLAUDE.md` holds only what applies to every change, at most 6000 characters. | `CLAUDE.md`, `architecture/src/test/java/dev/projectf/architecture/ClaudeMdBudgetTest.java` | test |
| On-demand docs behind a "read it when" table | An agent reads a doc when its situation calls for it, instead of carrying every doc into every session. ADR file names are the index. | `CLAUDE.md#read-it-when`, `docs/workflow.md`, `docs/adr/` | prose |
| A glossary as the reuse check | If the word exists, the thing usually does too. Searching the glossary and the code before adding a type is the cheapest guard against a second way to do what already has one. Domain terms only, each added in the commit that first uses it. | `GLOSSARY.md`, `CLAUDE.md#scope`, `CLAUDE.md#done` | prose |
| Agent docs state constraints and intent | A description of how the system behaves goes stale, and one that disagrees with the code misleads more than a missing one. Behaviour is what the code is for. | `CLAUDE.md`, `docs/workflow.md` | prose |
| Few prose rules, pruned | Agents treat every passing correction as permanent law, and accreted rules bury the ones that matter. Agents propose rules in `Next:`; editing `CLAUDE.md` or a gate config needs a human's confirmation, whether by an edit or by a shell write; failure rows not hit for six months are deleted. | `.claude/settings.json`, `.claude/hooks/guard-writes.sh`, `CLAUDE.md#scope`, `.claude/skills/upgrade-deps/SKILL.md` | build |
| No over-fencing | A scolded agent adds defensive rules until no legal work remains. The human owns rules and configuration, so an agent's restriction reaches the repo only as a proposal the human accepts. Audit for self-imposed restrictions. | `CLAUDE.md#role`, `.claude/settings.json` | build |
| Decisions in commits, not in Markdown | Agents generate design docs nobody reads. A decision lives in the commit that makes it, as a `Decision:` trailer next to its Why. An ADR only for a decision that is hard to reverse, surprising and a real trade-off. New Markdown files only when the task names one. | `CLAUDE.md#scope`, `CLAUDE.md#final-message`, `docs/adr/` | prose |
| Context in the directory structure | Boundaries are the first thing to erode when code is cheap to write. Each Maven module's dependencies limit what its code can import: `core` has no JavaFX and `viewmodel` only `javafx-base`, so a ViewModel cannot touch the scene graph or the UI thread. | `core/pom.xml`, `viewmodel/pom.xml`, `ui/pom.xml` | build |

## Enforcement: rules the build checks

| Practice | Why | Where it lives | Kind |
|---|---|---|---|
| One verify command | "Done" has one definition, and the agent can check it itself. `./mvnw verify` runs every gate for humans. Agents run `verify.sh`, which formats first and prints only what to fix. | `pom.xml`, `.claude/scripts/verify.sh` | build |
| Verify before the session ends | A red tree is caught before the human reads the session. The Stop hook runs `verify.sh` when the tree changed since the last pass, and sends the agent back once on red. | `.claude/hooks/stop-verify.sh`, `.claude/settings.json` | build |
| Reusable scripts and skills | The agent reuses the same driver every time, which saves tokens and makes the driver testable. Loops and fan-outs run inside a script, not through the context window. Project scripts run without a permission prompt. | `.claude/scripts/`, `.claude/skills/upgrade-deps/SKILL.md`, `.claude/settings.json` | prose |
| Architecture tests | Boundaries fail the build instead of eroding. Only the composition root reaches `core` from `ui`; Views bind to ViewModel properties and do not listen; `Platform.runLater` only in the UI-thread adapter. | `architecture/src/test/java/dev/projectf/architecture/UiRulesTest.java` | test |
| Fenced packages | What a package does not export cannot be depended on, so reading narrowly is safe. Packages meet only through interfaces (ports), records, enums and exceptions, with no cycles between them. | `architecture/src/test/java/dev/projectf/architecture/FenceRulesTest.java` | test |
| UI built in code, no FXML | One way to build a View, checked by the compiler and the architecture rules, which cannot see FXML wiring. Styling is AtlantaFX plus CSS. There is no `javafx-fxml` dependency. | `ui/pom.xml` | build |
| Nullability | Non-null by default, exceptions marked `@Nullable`. Every package, test-only ones included, has a `package-info.java` with `@NullMarked`, and NullAway fails the compile on a violation. | `config/errorprone.cfg`, `pom.xml` | build |
| Static analysis with warnings as errors | Whole classes of mistake are caught mechanically: javac `-Xlint:all -Werror`, Error Prone with a curated set of extra checks, NullAway, Checkstyle. | `pom.xml`, `config/errorprone.cfg`, `config/checkstyle.xml` | build |
| Formatting is mechanical | Formatting never appears in a review, and never costs an agent a failed round. Spotless runs google-java-format and a generic format; every file is LF. | `pom.xml`, `.gitattributes` | build |
| Anti-slop rules | Code agents write goes wrong in recognisable ways. Concrete classes are final; no Util, Helper, Manager or Impl names; no sleeping; `Optional` only as a return type; static fields final; no catching `Exception`; limited nesting; no wildcard imports. | `architecture/src/test/java/dev/projectf/architecture/AntiSlopRulesTest.java`, `config/checkstyle.xml`, `config/errorprone.cfg` | test |
| No code comments | Comments go stale, cannot be checked, and agents use them to justify workarounds. Only `///` contracts on interfaces (ports) and their methods are allowed. | `config/checkstyle.xml` | build |
| No suppressions | A suppressed warning is a fix not made. `@SuppressWarnings` is banned; allowing a key is a human edit of the Checkstyle config. | `config/checkstyle.xml` | build |
| Lint messages as instructions | The message is the agent's first clue, so it says what to fix at the root, then what not to do. Every Checkstyle module carries a message, every ArchUnit rule a `because`, every Enforcer rule a message. | `config/checkstyle.xml`, `pom.xml`, `architecture/src/test/java/dev/projectf/architecture/` | prose |
| Config as data, checked both ways | Values that vary between installations are tuned without touching code, and no key is orphaned. Only a value the human names becomes configuration. The binder, its two-way check and the `Config-Key:` commit rule are built with the first key. | `docs/adr/0001-config-binding.md`, `CLAUDE.md#scope` | prose |
| Pinned toolchain and versions | The same build on every machine. JDK 25, Maven through the wrapper, every plugin pinned, every dependency converging on one version. | `pom.xml`, `.mvn/wrapper/maven-wrapper.properties` | build |
| Every version bump in a human-started session | A bump is a decision with a risk, so it is made while the human watches. `/upgrade-deps` lists the classified updates, the human picks, and the agent bumps only that and verifies. | `.claude/skills/upgrade-deps/SKILL.md`, `.claude/scripts/dependency-updates.sh`, `config/versions-rules.xml` | prose |
| `verify` stays offline | The gate gives the same answer tomorrow and does not fail on the network. No update check is bound to the lifecycle: versions-maven-plugin sits in `pluginManagement` only. | `pom.xml` | prose |
| The harness doc cannot drift | This table is only worth reading while it is true. `verify` checks every pointer, headings included, and every Kind. | `architecture/src/test/java/dev/projectf/architecture/HarnessDocPointersTest.java` | test |
| Unattended sessions are fenced | With nobody present, a prompt has no one to answer it, and a runaway ticket has no one to stop it. Each AFK ticket runs in `claude -p` with permission prompts off, so every `ask` rule acts as a deny and a guarded edit becomes a proposal in `Next:`; it stops at 150 turns or 5 USD. | `.claude/scripts/afk.sh`, `.claude/settings.json` | build |

## Workflow: how a session runs

| Practice | Why | Where it lives | Kind |
|---|---|---|---|
| Tests that read well when they fail | The failure message is the agent's first clue: when it names the behaviour and the wrong value, the next step is a diagnosis. AssertJ only; test names are sentences about the behaviour; floats with a tolerance; nothing disabled or skipped; hand-written fakes of ports instead of Mockito. | `architecture/src/test/java/dev/projectf/architecture/TestRulesTest.java` | test |
| Minimal tests | A test of a getter or of wiring costs upkeep and catches nothing. One TestFX smoke test, named in an allowlist; ViewModel tests go through the public API only. | `architecture/src/test/java/dev/projectf/architecture/TestRulesTest.java` | test |
| ViewModel tests check visible behaviour | What a View can see is the contract; a test of a getter or a one-to-one binding only pins the implementation. | `CLAUDE.md#done` | prose |
| Collections asserted through `extracting` | A failure then prints values rather than object identities. | `CLAUDE.md#done` | prose |
| A failure protocol | It ends the loop where an agent keeps trying things; a fix chosen before the cause is named is a guess. Read the first error, check the table, state the cause, one hypothesis per attempt, stop after two failed fixes. | `docs/workflow.md#when-verify-or-a-test-fails` | prose |
| A failure-mode table | Most of what goes wrong has gone wrong before, and the known cause is often not what the message suggests. Rows come only from failures actually hit, and rows not hit for six months are deleted. | `docs/workflow.md#known-failures`, `CLAUDE.md#done`, `.claude/skills/upgrade-deps/SKILL.md` | prose |
| A yes/no done checklist | Criteria that can be verified beat criteria that can only be aspired to. Each line is yes or no, and a no is not done. | `CLAUDE.md#done` | prose |
| The smallest coherent patch | Diffs stay reviewable, and abstractions appear once a second use exists, not in advance. Touch what the task names; for a larger structural change, stop, name the dependency chain and wait. | `CLAUDE.md#scope` | prose |
| Fix clashes at their cause | A clash between a framework and the change, patched at the symptom, spreads workarounds such as timers papering over threading. Views do not listen or call `Platform.runLater`, nothing sleeps, and a clash the agent cannot fix is reported. | `architecture/src/test/java/dev/projectf/architecture/UiRulesTest.java`, `architecture/src/test/java/dev/projectf/architecture/AntiSlopRulesTest.java`, `CLAUDE.md#scope` | test |
| Contract-shaped commit messages | The human reviews faster, and the next agent can read why something was built before reversing it. A session with a diff ends with its commit message plus `Next:`. The hook rejects a message that breaks the format, and the first `verify` in a clone installs it (execution install-git-hooks). | `CLAUDE.md#final-message`, `.githooks/commit-msg`, `pom.xml` | build |
| A fresh-session prompt | Long contexts degrade, and the handover is best written by the one who knows what matters. At a natural stopping point, `Next:` says whether a fresh session would go better and gives its standalone prompt. | `CLAUDE.md#final-message` | prose |
| Agents do not publish | What leaves the machine is the human's call. `git push` is denied to agents. | `.claude/settings.json` | build |
| Unattended runs started by a request | A queue of prepared tickets gets worked while the human is away. The human asks in a session and never runs the script; `/afk` checks the tickets while they are still there, then starts the runner. Each ticket gets a fresh `claude -p`, so its context starts clean and one failure does not spoil the rest. One worktree and branch `afk/<effort>` per effort, one commit per ticket, a report, no push; review and merge are the human's. | `.claude/skills/afk/SKILL.md`, `.claude/scripts/afk.sh`, `.claude/skills/afk-ticket/SKILL.md#steps` | prose |
| An interrupted ticket resumes | A closed terminal or a crash mid-ticket loses neither the work nor the context. Each ticket's session id is written beside `Status: claimed`, and the next run for the effort resumes that session in the same worktree, uncommitted diff included, before the rest of the queue. | `.claude/scripts/afk.sh`, `.claude/skills/afk-ticket/SKILL.md#one-ticket-no-human` | prose |

## Planning

| Practice | Why | Where it lives | Kind |
|---|---|---|---|
| Plan in proportion to expected pain | Expected pain is the chance a decision changes times the cost of changing it. Settle schemas and core abstractions up front; do not argue about button colours. A decision that hurts to change gets an ADR. | `docs/adr/` | prose |

## Agent behaviour

| Practice | Why | Where it lives | Kind |
|---|---|---|---|
| A role and a line of predecessors | An agent that sees a legitimate, continuous environment spends fewer tokens validating it and acts more decisively. `CLAUDE.md` names the role, the human owner and the product pillars (not defined yet); predecessors' notes are commit bodies, read per path. | `CLAUDE.md#role` | prose |
| Block, do not ask, when unattended | A question asked with nobody present is never answered, and a guess at what the human would say is worse than none. Where `CLAUDE.md` says to ask, stop or wait, an AFK session blocks the ticket: its diff goes to a named stash, the reason and the proposal to the ticket's comments, and the run moves on. Tickets that wait on it are skipped, and a session that ends without resolving its ticket is blocked by the runner. | `.claude/skills/afk-ticket/SKILL.md#block-the-ticket`, `.claude/scripts/afk.sh` | prose |
