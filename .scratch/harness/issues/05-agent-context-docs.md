Type: grilling
Status: resolved
Blocked by: 03

# Agent context docs

## Question

What do the always-loaded and on-demand agent docs contain?

- CLAUDE.md skeleton: Role, scope rules, done checklist (yes/no lines), final-message contract, fresh-session prompt rule, "reuse before you create", module map, the "read it when" table, the product pillars placeholder.
- Glossary: location (`GLOSSARY.md` at the root, as the domain-modeling skill expects, or `docs/glossary.md`), format, and the "add the word before using it" rule.
- `docs/workflow.md`: failure protocol and the failure-mode table format.
- Budget: a size limit for CLAUDE.md, and whether it is checked.

## Answer

Settled in a grilling session on 2026-11-28/29. The agreed texts are assets: [CLAUDE.md draft](../assets/05-claude-md-draft.md) (2748 characters) and [docs/workflow.md draft](../assets/05-workflow-md-draft.md). The build task copies them as they are.

**Files:** only a root `CLAUDE.md`. No `AGENTS.md` and no per-module `CLAUDE.md`: the repo works only with Claude Code, and a second file is a second copy to keep in step.

**CLAUDE.md sections:** Role, Modules, Scope, Done, Final message, Read it when.
- **Role** states only what survives more automation: a line of agents, and a human owner who decides product direction, configuration and rules. Rejected: "one human, who reviews every diff", which goes stale once review is automated. Predecessors' notes are commit bodies, read per path (`git log --format='%h %s%n%b' -- <path>`) before reversing something, because a `Decision:` trailer alone lacks the `Why:`. The English-artifacts rule lives here.
- **Product pillars** are one instruction line ("not defined yet; ask before a change that depends on product direction"), not an empty heading, which would invite agents to invent them.
- **Modules:** one line of intent per Maven module. ArchUnit enforces the boundaries; the map says where new code goes before the build goes red.
- **Scope:** six rules. Stop and name the dependency chain for a structural change; simple version first, generalize at the second use; search `GLOSSARY.md` and the code before adding a type; fix a clash between a rule or framework and the change at its cause, or report it; configuration only when the human names it; change `CLAUDE.md` or add a Markdown file only when the task names it.
- **"Reuse before you create"** is that search rule. No list of building blocks: it would be a copy of what `rg` shows and go stale with every new class.
- **Done:** six yes/no lines, "a no is not done": `verify` passes; the diff touches only what the task names; new domain words are in `GLOSSARY.md`; ViewModel tests check behaviour a View can see; collection assertions go through `extracting`; a failure that took more than one attempt, or whose cause differed from its message, has a row in `docs/workflow.md`. The two test lines are the prose rows "Gate set" left open, so no `docs/testing.md`. Rules that gates enforce (comments, suppressions, test names) are not repeated.
- **Final message:** when a session leaves a diff, it ends with the commit message in the map's format, then `Next:` when anything belongs there. Otherwise the agent just answers. The format block moves here from the map's Notes; it is the only copy agents read. To keep it from becoming busywork: `Decision:` only for choices a reviewer cannot read from the diff, empty trailers and an empty `Next:` are omitted, and the fresh-session verdict and prompt come only at a natural stopping point. `Next:` carries open questions and proposals not applied (rules, configuration keys). The agent commits only when asked.
- **Read it when:** two rows. `docs/workflow.md` when `verify` or a test fails, and `docs/adr/` when a change touches what an ADR file name names (the file names are the index, since `ls` is free). `GLOSSARY.md` is already named in Scope. `docs/harness.md` is for the human (map Notes).
- **"Plan in proportion to expected pain"** is a human planning practice, not an agent rule: a `prose` row in `docs/harness.md` only.

**Who edits:** the agent changes `CLAUDE.md` only when the task names it, and proposes rules in `Next:`. This guards against sediment and over-fencing. How it is enforced (e.g. a permissions `deny`) belongs to "Claude Code configuration".

**Glossary:** `GLOSSARY.md` at the root, in the domain-modeling skill's format (`**Term**:` definition, `_Avoid_:`), domain terms only: general programming concepts such as port, adapter, ViewModel and composition root stay out. It starts with its heading and an empty `## Language` section, because the app has no domain yet. The agent adds a term itself in the same commit that first uses it, so the human sees it in the diff.

**`docs/workflow.md`:** the failure protocol (read the first actual error; check the table; state the cause in one sentence before editing; one hypothesis per attempt; after two failed fixes stop and report the error, each hypothesis and what it showed) and the table `Symptom | Cause | Action | Last hit` (`YYYY-MM`). The table starts empty. The agent adds rows (criterion in Done, nowhere else) and updates `Last hit` when a row matches. Rows with `Last hit` older than six months are deleted in the `/upgrade-deps` session, which makes "rows that stop happening are deleted" checkable.

**Budget:** `CLAUDE.md` at most 6000 characters (about 1500 tokens), measured in characters, because agents get around a line limit by joining lines. A JUnit test in `architecture` checks it, next to the `docs/harness.md` pointer check. Message: `CLAUDE.md is <n>/6000 characters; delete a line that no longer changes agent behaviour; do not shorten wording or move rules into another always-loaded file`. The `docs/harness.md` row for the thin always-on file has `Kind` `test`.

## Comments

- 2026-11-29, from "Claude Code configuration": the Done line in the [CLAUDE.md draft](../assets/05-claude-md-draft.md) now reads "`.claude/scripts/verify.sh` passes (it formats, then runs `./mvnw verify`)", because agents verify through that script.
