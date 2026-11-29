Type: task
Status: resolved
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

## Answer

Built on 2026-11-29 on Windows 11 (Git Bash). Files: `.claude/scripts/lib/tree-stamp.sh`, `.claude/hooks/stop-verify.sh`, `.claude/scripts/verify.sh` (one line).

**What was built:**
- **The stamp is content-addressed.** `tree_stamp` copies the real index (`git rev-parse --git-path index`, so it works in linked worktrees) to `target/tree-stamp.<pid>.index`, runs `git add -A -- . ':(exclude).scratch'` and `git rm -r --cached -- .scratch` against that copy through `GIT_INDEX_FILE`, prints `git write-tree` and deletes the copy. The stamp is the git tree id of the working tree's content: tracked and untracked, non-ignored files, `.scratch/` left out whether committed or not. What is committed does not enter it, so a commit or an `--amend` of verified work keeps the stamp.
- **`tree_changed` is gone, and with it the "no diff, skip" shortcut.** The hook skips only on `stop_hook_active: true` or when `target/verify.stamp` equals the current stamp.
- **`verify.sh` deletes the stamp if `tree_stamp` fails,** instead of leaving an empty file.

**Decisions taken:**
- **No stamp at all (fresh clone, after `clean`): one build.** A cheaper rule would have to trust `HEAD`, which is the very gap this ticket closes: a commit after a PASS, then `clean`, would end unverified. One build per clone or `clean` costs ~11–12 s once.
- **Copy the real index rather than `git read-tree HEAD` into an empty one.** The copy keeps git's stat cache, so unchanged files are not rehashed; an empty index would hash every file at every Stop.
- **One stamp, not a history of verified trees.** Going back to an older verified tree (e.g. deleting a file added after the last PASS) builds again.
- **`docs/harness.md` row "Verify before the session ends" unchanged.** "when the tree changed since the last pass" still holds; "tree" now means content, not the diff against `HEAD`.

**Measurements** (runner `target/stop-cases.sh`, not committed: pipes Stop input into the hook, a build is detected by `target/verify.log` reappearing). All 21 cases matched:

| Case | Exit | Build | Time |
|---|---|---|---|
| after a PASS, nothing changed (6 runs) | 0 | no | 188–207 ms |
| after a PASS, verified changes committed | 0 | no | 204 ms |
| then `--amend` (message only) | 0 | no | 202 ms |
| only `.scratch/` changed (tracked edit + untracked file), uncommitted | 0 | no | 205 ms |
| the same, committed | 0 | no | 200 ms |
| `stop_hook_active: true` on a changed tree | 0 | no | 53 ms |
| untracked, non-ignored file after a PASS | 0 | yes | 11.1 s |
| same tree again | 0 | no | 250 ms |
| that file removed again | 0 | yes | 10.7 s |
| green edit after a PASS, committed | 0 | yes | 11.1 s |
| same commit again | 0 | no | 207 ms |
| red edit (Checkstyle `//` comment) after a PASS, committed | 2 | yes | 6.8 s, filtered failure on stderr |
| red tree, `stop_hook_active: true` | 0 | no | 42 ms |
| red tree again (the red run deleted the stamp) | 2 | yes | 6.5 s |
| no stamp, tree is the committed `HEAD` | 0 | yes | 12.0 s |
| stamp written by that build | 0 | no | 191 ms |

The no-build path costs ~0.2 s, the same as the diff-based stamp measured in "Claude Code settings and verify hook" (0.2–0.3 s).

**Side effect:** `git add` on the index copy writes loose blob objects for modified and untracked files, as any `git add` does. `git gc` collects the unreferenced ones.

**Not verified:**
- The hook firing from Claude Code itself; every case was piped input.
- Linux or macOS.
- A large tree: the stamp's cost grows with the number of files git must stat, and was measured only on this skeleton (75 tracked files).
- Two Stops of one worktree at once (the index copy is per process id, so they should not collide).
