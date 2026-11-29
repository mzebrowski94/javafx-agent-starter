Type: task
Status: open
Blocked by: —

# Stop hook on committed trees

## Question

Close the gap found in the 2026-11-29 retrospective: the Stop hook skips any tree with no diff against `HEAD`, so a change committed after the last PASS (a commit or a `--amend` after `verify.sh`) ends the session without a build. `tree_changed` and `tree_stamp` in `.claude/scripts/lib/tree-stamp.sh` both measure the diff against `HEAD`, so the stamp also changes when verified work is merely committed.

- Make the stamp content-addressed: a hash of the tree's content outside `.scratch/` (e.g. `git write-tree` over a temporary index built from the working tree), independent of what is committed. `verify.sh` writes it on PASS as today.
- The Stop hook skips only when the current stamp equals the last PASS stamp. Drop the "no diff, skip" shortcut. Decide and record what happens with no stamp at all (fresh clone, after `mvn clean`): one build, or a cheaper rule.
- Keep `.scratch/` out, committed or not: ticket edits never trigger a build ("Claude Code configuration").
- Bash and `git` only, as today. Measure the hook's no-build path; it runs at every Stop.
- Update the `docs/harness.md` row "Verify before the session ends" if its wording no longer holds.
- Done when, on Windows (Git Bash), by piping hook input as "Claude Code settings and verify hook" did:
  - after a PASS, committing the verified changes: no build;
  - an edit after a PASS, then a commit: one build, and exit 2 when red;
  - only `.scratch/` changed, committed or not: no build;
  - an untracked, non-ignored file after a PASS: one build;
  - `stop_hook_active: true`: no build;
  - `verify.sh` passes.
