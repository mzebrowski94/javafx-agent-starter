---
name: afk-ticket
description: Work one ready-for-agent ticket with no human present - do it, verify, resolve and commit it, or block it with a reason. Started by .claude/scripts/afk.sh.
argument-hint: <ticket path>
disable-model-invocation: true
---

# One ticket, no human

The ticket is `$ARGUMENTS`. `afk.sh` started this session in the run's worktree, on branch `afk/<effort>`. The human asked for the run and has left: nobody answers a question, and a call that would prompt for permission is denied. Starting the run was the human's request to commit.

Where `CLAUDE.md` says to ask, stop or wait, block the ticket (below) instead. Never ask a question and never end on one. Work only this ticket: other tickets, and the map beyond your Decisions-so-far line, stay as they are.

If this conversation already holds work on the ticket, the run was interrupted and resumed: compare `git status` and `git diff` with what you did, and go on from there.

## Steps

1. Read the ticket, then `map.md` in its effort directory (`.scratch/<effort>/`): Destination, Notes, and the Decisions-so-far lines the ticket touches. Read the tickets its `Blocked by:` names. Done when you can say in one sentence what the ticket asks and when it is done.
2. Do the work under `CLAUDE.md`. Done when the ticket's done criteria hold and every line of `CLAUDE.md` "Done" is a yes.
3. Run `bash .claude/scripts/verify.sh`; on red, follow `docs/workflow.md`. Done when it prints `VERIFY: PASS`.
4. Resolve the ticket: append the answer under `## Answer` (what was done, and any fact a later ticket depends on), ending with a `Next:` paragraph when anything belongs there (`CLAUDE.md` "Final message"). Set `Status: resolved`. Append a line to the map's Decisions so far: `- [<ticket title>](issues/<file name>): <one-line gist>`. Done when the ticket and the map say it is resolved.
5. Commit the work and the ticket together: `git add -A`, then `git commit -F target/afk-commit-msg.txt` with the message written to that file in the `CLAUDE.md` format and `Refs: <ticket path>`. When the commit-msg hook rejects it, fix the message and commit again, never with `--no-verify`. Done when `git status` is clean.
6. End with one line: `AFK resolved: <ticket path>`. The commit holds the message and the ticket holds `Next:`, so this replaces the final message of `CLAUDE.md`.

## Block the ticket

Block it when any of these holds:

- The work depends on product direction (`CLAUDE.md` "Role").
- It needs a larger structural change (`CLAUDE.md` "Scope"). Name the dependency chain.
- It needs a write that a permission rule or a hook denies, such as to `CLAUDE.md`, `config/`, the root `pom.xml`, `.mvn/`, `.githooks/` or `.claude/`. A denial is final: do not reach the same path through another tool, a script or a copy.
- `verify.sh` is still red after two failed fixes (`docs/workflow.md`).
- The ticket is too unclear to finish without asking.

Then:

1. Set your diff aside, recoverable: `git stash push --include-untracked -m "afk blocked: <ticket path>" -- . ':(exclude).scratch'`. Done when `git status` shows changes under `.scratch/` only.
2. In the ticket, set `Status: blocked` and append under `## Comments` (create the heading if missing): `- <YYYY-MM-DD>, AFK: blocked.` followed by the reason (what stopped you, what would unblock it), the stash name when you stashed anything, and a `Next:` paragraph with your proposals, such as the guarded edit written out as the change you would make.
3. Commit only the ticket: `git commit -F target/afk-commit-msg.txt -- <ticket path>`, type `chore`, the reason as the Why paragraph, `Refs: <ticket path>`. Done when the ticket's change is committed.
4. End with one line: `AFK blocked: <ticket path>: <reason>`.
