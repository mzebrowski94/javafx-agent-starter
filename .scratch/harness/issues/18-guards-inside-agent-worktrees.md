Type: task
Status: open
Blocked by: —

# Guards inside agent worktrees

## Question

Close the gap found in "Shell writes to guarded paths" and the 2026-11-29 retrospective: agents dispatched with `isolation: "worktree"` work in `.claude/worktrees/<name>/`, but the `Edit(/…)` ask rules and `.claude/hooks/guard-shell-writes.sh` are rooted at the main checkout (`$CLAUDE_PROJECT_DIR`). Agents edited `CLAUDE.md`, `pom.xml` and `.claude/settings.json` in their worktrees without a prompt.

- Extend the hook so that a path inside `.claude/worktrees/<name>/` is matched against the ask rules with that prefix stripped. This applies to Bash commands (a relative path resolved against a worktree `cwd` included) and to the `Edit`, `Write` and `NotebookEdit` tools (`tool_input.file_path`, or the notebook path field).
- For the file tools, ask only for worktree paths: main-checkout paths are already covered by the `Edit(/…)` rules, and a second prompt is noise.
- Widen the `PreToolUse` matcher in `.claude/settings.json` accordingly. Decide whether the hook keeps its name now that it guards more than shell writes; if renamed, the `docs/harness.md` pointers must follow (the pointer check fails otherwise).
- Check against the hooks docs that `PreToolUse` hooks fire for a subagent's tool calls, and record it with the date.
- Keep the existing 82 cases passing. Save the case table you test with in the ticket answer (input, expected), so the next change can rerun it.
- Done when, on Windows (Git Bash), piped hook input gives `ask` for an `Edit` of `<root>/.claude/worktrees/x/CLAUDE.md`, a `Write` of `<root>/.claude/worktrees/x/config/a.xml`, and Bash `echo x >> pom.xml` with `cwd` `<root>/.claude/worktrees/x`; nothing for an `Edit` of `<root>/CLAUDE.md` (the rule covers it), `<root>/.claude/worktrees/x/core/src/Foo.java`, or `cat CLAUDE.md` in a worktree; `verify.sh` passes.
