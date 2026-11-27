The initial principles upon which I would like to base the project I will be developing alongside AI. This file will serve as the foundation for the project.

# Context: what the agent knows

A thin always-on file	CLAUDE.md holds only what applies to every change: scope rules, the done checklist, the design pillars, the module map.	Rules that are always loaded are always paid for. Keeping the file short keeps the important lines from drowning.

On-demand docs behind a "read it when" table

A glossary as the reuse check	docs/glossary.md has one word per concept, and a new domain word must be added before it is used. CLAUDE.md lists the existing building blocks under "reuse before you create".	If the word exists, the thing usually does too. It is the cheapest guard against an agent building a second way to do what already has one.

Docs written for the reader they have	Agent-facing docs state constraints and intent, never how a system behaves - "that is what the code is for".	A description that disagrees with the code misleads an agent more than a missing one.

Keep prose rules minimal and prune them aggressively. Agents treat every passing correction as permanent law and record it everywhere. The result is an append-only garbage dump of rulings, reversals, and history.

Watch for "over-fencing". Agents that get scolded add so many defensive rules that no legal work remains. Audit for self-imposed restrictions.

Don't let agents bury decisions in Markdown. Agents love generating design docs (one project produced about 1,500 Markdown files nobody could read). Keep planning artifacts small and consumable.

Use "code mode" for orchestration. Instead of exposing many tools directly, let the agent write JavaScript/TypeScript that calls tools. This handles loops, conditions, and big fan-outs without passing every intermediate result through the context window.

# Enforcement: rules the build checks

Wrap verification in reusable CLIs and skills. The agent reuses the same driver every time, which saves tokens and makes the driver itself testable. Eg. One verify command everywhere	.claude/scripts/verify.sh formats, compiles, lints and tests, identically on the desktop, in a sandbox and in the cloud.	"Done" has one definition, and the agent can check it itself.

Architecture tests per module. Guided by ArchUnit. Module boundaries are the first thing to erode when code is cheap to write. These cannot.

Fenced packages	Systems live in packages by domain, package-private by default, meeting only through declared ports. The agent's "read narrow" rule becomes safe: what a package does not export cannot be depended on.

Nullability Every package has a package-info.java with JSpecify's @NullMarked: non-null by default, exceptions marked @Nullable. NullAway enforces it at compile time; a violation fails the build.

Static analysis with warnings as errors	Spotless, Error Prone, NullAway in JSpecify mode, -Xlint:all -Werror (ADR 0005).	Whole classes of mistake are caught mechanically, and formatting never appears in a review.

Config as data, checked both ways	Every tunable lives in a .properties file bound to a record. A key with no record, or a record field with no key, fails the build.	No magic numbers, no orphan keys, and I can tune the feel without touching code.

Put context in the directory structure. Example: top-level electron-main/ and electron-renderer/ directories, with cross-imports banned by a dependency-graph analyzer and lint rules. This stops agents from importing main-thread code into the renderer and causing jank.

Add an anti-slop lint ruleset for your language

# Workflow: how a session runs

Tests that read well when they fail	JUnit 5, AssertJ for every assertion, Mockito only at real boundaries. A test is named for the behaviour, so a failure reads as a sentence (movesAnEntityByItsVelocityEachStep); collections are asserted through extracting, so a failure prints values rather than PooledEntity@1a2b; floats always with an explicit tolerance. The failure message is the agent's first clue. When it names the behaviour and the wrong value, the next step is a diagnosis, not a debugging session.

A failure protocol	Read the actual error; check the table of known failures; state the cause in one sentence before editing; one hypothesis per attempt; two failed fixes and stop.	It ends the loop where an agent keeps trying things. A fix chosen before the cause is named is a guess.

Write lint error messages as instructions. The message should tell the agent to fix the root cause, not patch around it.

A failure-mode table	Every failure actually hit is a row in docs/workflow.md: symptom, real cause, action. Rows that stop happening are deleted.	Most of what goes wrong has gone wrong before, and the known cause is usually not what the message suggests.

A yes/no done checklist	dedicated lines in CLAUDE.md, each one checkable by the agent itself. "A no is not done."	Quality criteria that can be verified beat ones that can only be aspired to.

The smallest coherent patch	Touch what the task names. If it needs a larger structural change: stop, name the dependency chain, wait. The simple version comes first; a general, reusable one only when a second place that needs it already exists.	Diffs stay reviewable by one person, and abstractions appear when they are needed, not in advance.

A contract for the final message	The fewest words that carry the information, and always what the diff cannot show: the cause diagnosed, decisions the agent took, the tuning keys added, a suggested commit message.	I review faster, and I know which numbers to play with after a gameplay change.

A fresh-session prompt	At a natural stopping point the agent says whether the next step would go better in a new session, and writes the standalone prompt to start it.	Long contexts degrade. The handover is written by the one who knows what matters.

Ban most code comments. Comments go stale, humans rarely read them, they can't be enforced, and agents use them to justify workarounds ("this setTimeout is needed because…").

Fix architecture clashes instead of patching symptoms. Example from Cursor: agents added imperative timers (setTimeout, requestAnimationFrame) everywhere to paper over a clash between VS Code's imperative style and React's declarative style. The result was GC pressure and lag.

# Planning

Plan before you build, in proportion to "expected pain". Expected pain = probability the decision will change × cost of changing it. Don't argue with the model about button colours. Do get database schemas and core abstractions right up front.

# Agent "behaviour management"

Give agents evidence of a legitimate, continuous environment. A clear role, a line of predecessors and their notes, doctrine, and policy. The agents spend fewer tokens validating the environment and act more decisively. The difference is purpose: rules about code quality belong in code; context about role and continuity can usefully live in prose.








