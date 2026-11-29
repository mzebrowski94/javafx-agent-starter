Type: task
Status: resolved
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


## Answer

Built on 2026-11-29 on Windows 11 (Git Bash), JBR 25.0.4.1. Files: `.claude/scripts/verify.sh`, `.claude/scripts/lib/tree-stamp.sh`, `.claude/hooks/stop-verify.sh`, `.claude/settings.json`; the root `pom.xml` gained one Spotless include, `.claude/hooks/*.sh` (the scripts were already covered).

**Decisions taken while building:**
- **The tree stamp lives in `.claude/scripts/lib/tree-stamp.sh`,** sourced by `verify.sh` and the hook. It defines `tree_changed` (any diff against HEAD or any untracked, non-ignored file, `.scratch/` excluded) and `tree_stamp` (`git hash-object` over `git diff HEAD --binary`, the untracked file names and their blob hashes). Git only, no `sha1sum`.
- **`verify.sh` runs Maven with `-B -ntp`** (batch mode, no transfer progress). The log is plain text, without colour codes or download lines. It deletes the stamp before building, so a red run never leaves an old stamp behind.
- **The filter keeps Checkstyle's audit lines and drops the plugin's summary.** Checkstyle prints each violation twice: once as an audit line with an absolute path (`consoleOutput`), and once as a module-relative `[line,col] (group) Check:` summary. The audit line becomes repo-relative after shortening, so it is the one kept. This makes the module-prefix question from "Claude Code configuration" moot for Checkstyle. For Spotless it is moot as well: after `spotless:apply`, the only Spotless failure left is a parse error, and that is reported once.
- **The "Failed to execute goal" line is kept, shortened to `<plugin>:<goal> failed on <module>: <message>`.** For Enforcer, the rule messages appear only in that block. Inside the block, lines already printed are dropped, so compiler errors appear once.
- **Also dropped:** the reactor `FAILURE [ n s]` line, `BUILD FAILURE`, the `COMPILATION ERROR :` header, Surefire's per-test `<<< FAILURE!` blocks (the summary after the run repeats them), stack frames, Checkstyle's `Audit done.`, Surefire's dump-file hint, and Spotless's "suppress with `<lintSuppressions>`" hint, which invites a suppression.
- **If the filter finds nothing** (a wrapper or JVM failure), `verify.sh` prints the last 30 log lines instead.
- **The hook's block message** starts with one line telling the agent to fix the cause and rerun `verify.sh` until PASS. It is followed by the `verify.sh` output.

**Measurements.** Same probes as "Maven skeleton and compiler gates" (not committed). Output lines include the closing `VERIFY: …` line. Tokens ≈ characters / 4.

| Probe | `-q` output | `verify.sh` output |
|---|---|---|
| green, warm | 0 lines | 1 line (`VERIFY: PASS`), 8.7–10 s (`spotless:apply` + `verify`) |
| Enforcer: unpinned plugin in `core` | 15 lines, ~280 tokens | 6 lines, ~140 tokens |
| Checkstyle: `//` comment + `catch (Exception)` | 12 lines, ~280 tokens | 4 lines, ~150 tokens |
| javac lint: raw type | 14 lines, ~230 tokens, without the warning text | 5 lines, ~100 tokens, warning text included |
| Error Prone + NullAway | 22 lines, ~420 tokens | 7 lines, ~140 tokens |
| Tests: one failing assertion | 27 lines, ~390 tokens | 8 lines, ~90 tokens |
| Spotless: misplaced brace | 24 lines, ~320 tokens | `VERIFY: PASS` (`spotless:apply` fixed it) |
| Spotless: whole file in CRLF | 54 lines, ~710 tokens | `VERIFY: PASS` (`spotless:apply` fixed it) |
| Syntax error (new probe: missing `;`) | | 3 lines, ~70 tokens, 2.9 s (google-java-format fails in `spotless:apply`) |

**Stop hook, checked by piping hook input into `stop-verify.sh`:**
- After a PASS, an unchanged tree: exit 0 in 0.2 s, and `target/verify.log` is not rewritten (no build).
- Only `.scratch/` changed: exit 0 in 0.3 s, no build.
- Red tree (failing test): exit 2 in 8.4 s, with the filtered failure on stderr.
- Same red tree with `stop_hook_active: true`: exit 0 in 0.1 s, so it blocks once.
- Tree green again: one build (10.4 s), exit 0. The next Stop is a no-op (0.3 s).
- Not checked: a tree with no diff at all, because another session's work was in the tree. The check is one `git diff --quiet` plus `git ls-files --others`.

**Settings and the `CLAUDE.md` check:**
- `.claude/settings.json` carries the allow and deny lists from "Claude Code configuration" as written, plus the `Stop` entry (`bash "$CLAUDE_PROJECT_DIR/.claude/hooks/stop-verify.sh"`, timeout 300 s).
- **Ask rules are `Edit(...)` only, not "both `Edit(...)` and `Write(...)`".** The permissions docs (code.claude.com/docs/en/permissions, checked 2026-11-29) say `Edit(path)` rules cover Write and NotebookEdit, and that a `Write(path)` rule with a path other than `*` "is accepted but does not match anything". So the `Write` half would have been dead config.
- **Checked live in this session:** the docs say project settings created mid-session are picked up. Probe writes to `CLAUDE.md` and `config/ask-probe.txt`, and an edit of `.claude/settings.json`, each raised a confirmation prompt in `auto` mode. The probe files were deleted.
- **Not yet observed:** the Stop hook firing from Claude Code itself (as opposed to piped input). The docs say the file watcher picks up hooks without a restart, but it is unconfirmed for a hook created mid-session. The first session that ends with a diff will show it.

**For the failure-mode table:** Spotless's parse-error text ("they must be fixed or suppressed") still reads like an invitation to suppress. If an agent reaches for `<lintSuppressions>`, that is a row.
