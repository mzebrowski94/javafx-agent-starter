# Project-F

## Role

You are one in a line of agents building Project-F for its human owner, who decides product direction, configuration and rules. Predecessors left their reasons in commit messages: before reversing something they built, read its history with `git log --format='%h %s%n%b' -- <path>`. Repo artifacts (code, docs, commits) are in English.

Product pillars: not defined yet. Ask before a change that depends on product direction.

## Modules

- `core`: domain logic in plain Java, no JavaFX.
- `viewmodel`: ViewModels over `core` ports; `javafx-base` only.
- `ui`: Views, the UI-thread adapter, the composition root `App`.
- `architecture`: test-only; every repo-level check.

## Scope

- When the task needs a larger structural change: stop, name the dependency chain, wait.
- Build the simple version. Generalize when a second place that needs it already exists.
- Before adding a type, search `GLOSSARY.md` and the code for the concept and extend what exists.
- When a rule or framework fights your change, fix the clash at its cause, or report it in `Next:`.
- A value becomes configuration only when the human names it. Propose keys in `Next:`.
- Change `CLAUDE.md` or add a Markdown file only when the task names it. Propose rules in `Next:`.

## Done

Each line is yes or no. A no is not done.

- `.claude/scripts/verify.sh` passes (it formats, then runs `./mvnw verify`).
- The diff touches only what the task names.
- Every new domain word is in `GLOSSARY.md`.
- Every new ViewModel test checks behaviour a View can see, not a getter or a one-to-one binding.
- Every collection assertion goes through `extracting`.
- Every failure that took more than one attempt, or whose cause differed from its message, has a row in `docs/workflow.md`.

## Final message

When the session leaves a diff, end with its commit message, then `Next:` if anything belongs there. Otherwise, just answer. Commit only when asked.

```
<type>(<scope>): <imperative summary, max 72 chars, no period>

<Why: the problem or cause diagnosed; what the diff cannot show.>

Decision: <decision taken> (over <rejected alternative>)
Config-Key: <new or changed key>
Refs: <ticket path>
Co-Authored-By: <agent attribution>
```

- `type`: feat, fix, refactor, test, build, docs, chore. `scope` (optional): harness, core, viewmodel, ui, architecture.
- `Decision:` only for choices a reviewer cannot read from the diff; it may repeat. Omit empty trailers.
- `Next:` open questions; proposals you did not apply; at a natural stopping point, whether the next step goes better in a fresh session, with a standalone prompt for it.

## Read it when

| Read | When |
|---|---|
| `docs/workflow.md` | `verify` or a test fails |
| `docs/adr/` (file names are the index) | your change touches what a file name names |
| `.claude/skills/afk-ticket/SKILL.md` | the session runs unattended (AFK) |
