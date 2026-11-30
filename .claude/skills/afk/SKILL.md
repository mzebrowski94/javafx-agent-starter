---
name: afk
description: Work wayfinder tickets unattended, in AFK mode. Use when the human asks to work, run or finish tickets "in AFK mode", "AFK" or "unattended", e.g. "work tickets 03-05 of afk in AFK mode" or "zrealizuj tickety 03-05 z afk w trybie AFK".
argument-hint: <effort> [ticket numbers]
---

# AFK run

The human wants tickets of one effort worked while they are away. Check the input while they are still here, start `afk.sh`, wait for it, report. Each ticket runs in its own `claude -p` session under `/afk-ticket`; you work none of them yourself.

1. Resolve the request. The effort is a directory `.scratch/<effort>/` holding `map.md` and `issues/`. The tickets are the numbers the human named, ranges expanded, or every ticket with `Status: ready-for-agent` when they named none. Done when you hold one effort and a list of numbers.
2. Check each ticket where the run will read it: in `.claude/worktrees/afk-<effort>/` when that worktree exists, otherwise in `HEAD` (`git show HEAD:<path>`), since the run branches from `HEAD`. Tell the human, in one list:
   - a ticket missing there or different from the main checkout's working copy: the run cannot see that version until it is committed, and merged into `afk/<effort>` when that branch exists;
   - `Status: claimed` with a `Session:` line: an interrupted ticket, resumed first;
   - `resolved` or `blocked`: skipped;
   - a `Blocked by:` ticket that is neither `resolved` nor earlier in this run: skipped;
   - any other status than `ready-for-agent` on a named ticket: ask whether to include it, and drop it on a no.
   Done when the human has confirmed the list. This is the last moment to ask anything.
3. Start the run in the background: `bash .claude/scripts/afk.sh <effort> <NN ...>` with the confirmed numbers. Tell the human it started, which tickets it holds, and that they can leave. Done when the command runs.
4. Wait for it to end; do not poll with sleep. Ask nothing, change nothing.
5. Report from `.scratch/<effort>/afk-report.md` in the worktree: each ticket as done (its commit), blocked (the reason from its `## Comments`) or skipped (why), the total cost, and the branch `afk/<effort>` with its worktree path to review. Reviewing, merging into `main` and removing the worktree are the human's: end the report with their commands, `<effort>` filled in, to run from the main checkout in this order:
   ```
   git log --oneline main..afk/<effort>
   git diff main...afk/<effort>
   git merge --ff-only afk/<effort>
   git worktree remove .claude/worktrees/afk-<effort>
   git branch -d afk/<effort>
   ```
   When a blocked ticket's diff went to a stash, add `git stash list` to find `afk blocked: <ticket path>`; the stash outlives the worktree. Say that `--ff-only` fails when `main` has moved since the run started, and that the worktree goes only after the merge.
