Type: task
Status: open
Blocked by: —

# Claude Code settings and verify hook

## Question

Build the agent's verify loop and the shared Claude Code settings from "Claude Code configuration".

- `.claude/scripts/verify.sh`: `spotless:apply`, then `./mvnw verify` (no `-q`), log in `target/verify.log`, `VERIFY: PASS` or the filtered errors, the tree stamp in `target/verify.stamp`. The filter and the stamp are as specified in that ticket's answer.
- `.claude/hooks/stop-verify.sh` and its `Stop` entry (timeout 300 s): skip on `stop_hook_active`, skip on an unchanged stamp or no diff (`.scratch/` excluded), otherwise exit 2 with the filtered output.
- `.claude/settings.json` with the allow, ask and deny lists from that answer. Write it last: once it exists, the agent's own edits under `.claude/` prompt.
- Bash, `git`, `grep` and `sed` only. Hooks are invoked through `bash "$CLAUDE_PROJECT_DIR/…"`.
- The commit adding `verify.sh` carries the `Decision:` trailer for the fast-subset deferral (revisit when a warm `verify` exceeds ~30 s).
- Done when, on Windows (Git Bash):
  - `verify.sh` prints only `VERIFY: PASS` on a green tree;
  - on each failing probe from "Maven skeleton and compiler gates" it prints the error with its file and line, the javac lint warning text included, and none of the dropped boilerplate. Record its line and token count per probe, next to the `-q` figures;
  - the Stop hook blocks once on a red tree, and runs no build when the tree is unchanged since the last PASS or only `.scratch/` changed;
  - an edit of `CLAUDE.md` asks for confirmation.
