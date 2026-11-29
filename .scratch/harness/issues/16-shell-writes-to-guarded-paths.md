Type: task
Status: open
Blocked by: —

# Shell writes to guarded paths

## Question

Close the gap found in "Agent docs": the `ask` rules are `Edit(...)` only, so a shell write to a guarded path (`CLAUDE.md`, `config/**`, `pom.xml`, ...) runs without a prompt. Decided with the human on 2026-11-29, after the "Ontologies as Guardrails" talk (a guardrail between the steps of the agent loop):

- A `PreToolUse` hook on `Bash`, `.claude/hooks/guard-shell-writes.sh`, invoked like the Stop hook (`bash "$CLAUDE_PROJECT_DIR/…"`). When the command names a guarded path and contains a write pattern (`>`, `>>`, `tee`, `sed -i`, `cp`, `mv`, `rm`, and the like), it returns `permissionDecision: "ask"` with a reason naming the path. Otherwise it prints nothing and exits 0, so the normal permission rules apply. It never returns `allow` or `deny`.
- `ask`, not `deny`: a false positive costs one prompt. The check is knowingly leaky (shell can always be obfuscated); it targets accidental writes, the only kind seen so far.
- The guarded paths have one source: prefer deriving them from the `ask` list in `.claude/settings.json` over a second copy in the hook.
- Bash, `grep` and `sed` only, like the other hooks (no `jq`). It runs on every Bash call, so keep it fast; record its time.
- Update the `docs/harness.md` row for the `ask` rules so it points at the hook too (Kind `build`).
- Done when, on Windows (Git Bash), piped hook input gives `ask` for `echo x >> CLAUDE.md`, `sed -i 's/a/b/' config/checkstyle.xml` and `cp x pom.xml`, and nothing for `cat CLAUDE.md`, `git diff pom.xml` and `./mvnw verify`; `verify.sh` passes.
