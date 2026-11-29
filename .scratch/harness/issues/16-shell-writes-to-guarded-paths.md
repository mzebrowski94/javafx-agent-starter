Type: task
Status: resolved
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

## Answer

Built on 2026-11-29 on Windows 11 (Git Bash 5.3), JBR 25.0.4.1. `.claude/scripts/verify.sh` prints `VERIFY: PASS`.

**Files:**
- `.claude/hooks/guard-shell-writes.sh` (new, 100755, LF): the hook. Bash builtins only: no `grep`, `sed` or other forks, which keeps it fast.
- `.claude/settings.json`: a `PreToolUse` entry with `"matcher": "Bash"`, `bash "$CLAUDE_PROJECT_DIR/.claude/hooks/guard-shell-writes.sh"`, timeout 10 s. The allow, ask and deny lists are unchanged.
- `docs/harness.md`: the row "Few prose rules, pruned" now says the confirmation covers an edit or a shell write, and it points at the hook too (Kind stays `build`).

**Hook contract, checked 2026-11-29** against code.claude.com/docs/en/hooks and code.claude.com/docs/en/permissions (a claude-code-guide subagent, then the permissions page re-read directly):
- The command is `tool_input.command`. `cwd` is a top-level field.
- The output is `{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"…"}}` on stdout, exit 0. For `ask`, the reason is shown to the user in the prompt. The top-level `decision` field is deprecated for PreToolUse.
- Exit 0 with no output: "the tool call continues through the normal permission flow … staying silent doesn't approve it". Any other non-zero exit except 2, or a timeout, is non-blocking, so a crash fails open.
- Precedence: "PreToolUse hooks run before the permission prompt. The hook output can deny the tool call, force a prompt, or skip the prompt." Deny and ask rules are evaluated whatever the hook returns. Between several hooks, `deny` > `defer` > `ask` > `allow`.
- **Not stated in the docs:** a hook `ask` overriding an allow rule such as `Bash(./mvnw *)`. "Force a prompt" implies it. Also not stated: whether a hook `ask` prompts in `bypassPermissions`. It does not matter much here, because no allow rule covers a write command, `./mvnw` and `verify.sh` never get an `ask` from the hook, and `bash .claude/scripts/*` names no guarded path.

**Decisions taken while building:**
- **The guarded paths are read from settings.json at every call.** The hook reads the `"ask"` array of `$CLAUDE_PROJECT_DIR/.claude/settings.json` and takes every `Edit(/…)` rule. A rule `X/**` guards `X` and everything below it. Any other rule is a glob over the repo-relative path. `//abs`, `~/` and relative Edit rules, `Bash(...)` rules and `settings.local.json` are not read. With no settings file or no ask list, it stays silent.
- **JSON without `jq`:** the first `"command"\s*:\s*"` is located with a bash regex. A `"command"` inside another string value cannot match there, because every quote inside a JSON string is escaped. `\\` and `\"` are swapped for control-character placeholders, the string ends at the next bare `"`, and `\n \t \r \/ \b \f` are decoded. `\uXXXX` is left as it is: Node's `JSON.stringify` uses it only for control characters. A missing key or an unterminated string fails open. The same code reads `cwd`.
- **The command is lexed, not grepped,** so it is a write to the named path that asks, not merely a path and a `>` anywhere in the command (`cat pom.xml > /tmp/x` stays silent). The lexer knows single quotes, double quotes (with bash's backslash rules), unquoted backslashes, comments, operators, and here-documents, whose bodies are skipped (`<<` and `<<-`). The command is split at `; & && | || |& ( ) \` newline`, and each simple command is checked. An unterminated quote fails open.
- **What counts as a write:**
  - redirections `> >> >| &> &>> <>`, and `>&` with a file name: the target is checked;
  - `tee rm rmdir unlink shred touch truncate mkdir chmod chown mv`: every operand;
  - `cp ln install`: the last operand only (so `cp pom.xml /tmp/x` is silent), every operand with `-t`/`--target-directory`;
  - `dd of=…`;
  - `sed`/`perl` only with `-i`, `-i.bak`, `-Ei`, `-pi` or `--in-place`; the script operand (after `-e`/`-f`, otherwise the first operand) is skipped;
  - `git checkout|restore|rm|mv`, after `-C x`/`-c x` and options;
  - leading `VAR=x`, `sudo env command builtin exec nice nohup time xargs` and their options are skipped to find the command.
- **Paths:** `\` becomes `/`, `/d/…` becomes `d:/…`, and absolute paths under the project root are made relative. That covers `D:\…` (quoted), `D:/…` and `/d/…`. A relative path is resolved against the input's `cwd`, followed through `cd DIR` inside the command, with `.` and `..` collapsed. A path outside the root, a `~` path or an unknown cwd (`cd`, `cd -`, or a cwd outside the root) never matches. Options (`-x`) are never paths.
- **Matching is case-insensitive** (over case-exact), because on NTFS `echo x > claude.md` overwrites `CLAUDE.md`. The cost is a prompt for a differently-cased name on Linux.
- **A glob operand counts when the guarded name matches it:** `rm *` and `rm -f *.md` ask (for `CLAUDE.md`), `rm -rf target/*` does not.
- **A cheap pre-filter:** when the cwd is the root and the command contains neither the first path component of any rule (`CLAUDE.md`, `config`, `.mvn`, `.githooks`, `.gitattributes`, `pom.xml`, `.claude`) nor a glob character, the hook exits before lexing.
- **The reason names the path and the rule:** `This command writes to config/checkstyle.xml, which the ask rule Edit(/config/**) in .claude/settings.json guards.` The first hit wins.
- **Timeout 10 s** (over the 600 s default): a stalled hook falls through to the normal rules after 10 s instead of 10 minutes.

**Checked by piping hook input** (JSON built with `JSON.stringify`, as Claude Code sends it, with `CLAUDE_PROJECT_DIR` in `D:\…` form; 82 cases, all as expected):
- Done-when cases: `echo x >> CLAUDE.md`, `sed -i 's/a/b/' config/checkstyle.xml` and `cp x pom.xml` give `ask`. `cat CLAUDE.md`, `git diff pom.xml` and `./mvnw verify` print nothing.
- `ask` also for: `./CLAUDE.md`; quoted `D:\…\pom.xml`; `/d/…/config/a.xml`; `D:/projekty/…/claude.md`; `cd config && sed -i … checkstyle.xml`; `cd core; echo x > ../pom.xml`; `tee -a .githooks/commit-msg`; `rm -rf config`; `mv .mvn/jvm.config /tmp/`; `cat > config/new.xml <<'EOF'`; `2>CLAUDE.md`; `&>> .gitattributes`; `dd of=pom.xml`; `perl -pi -e`; `sed -Ei`, `-i.bak`, `--in-place=.bak`; `git -C . restore CLAUDE.md`; `git checkout -- pom.xml`; `touch .claude/skills/x/SKILL.md`; `> .claude/settings.json`; `FOO=1 sudo -E cp a b pom.xml`; a bare `> CLAUDE.md`; JSON with spaces around `:`.
- **Nothing for:** `bash .claude/scripts/verify.sh`, `./mvnw spotless:apply`, `cat pom.xml > /tmp/x`, `grep … pom.xml 2>/dev/null | head`, `cp pom.xml /tmp/pom.bak`, `echo "a > CLAUDE.md"`, `cd core; echo x > pom.xml`, `rm -rf target/*`, a here-document to `notes.txt` whose body contains `> pom.xml`, `# echo x > CLAUDE.md`, `sed -n 1p pom.xml`, `sed 's/a/b/' pom.xml > out.txt`, `sed -i -f config/x.sed notes.txt`, `git log -- pom.xml`, `git checkout main`, `> .claude/settings.local.json`, `printf x > core/pom.xml`, `ls config/ > out.txt`, `>&2`, a cwd outside the root with a relative path.
- **Fails open (no output, exit 0) on:** empty input, `garbage`, no `command` key, a truncated JSON string, an unterminated shell quote.

**Time per call** (mean of 10, measured inside bash): bare `bash -c :` 15 ms; `./mvnw -B -ntp verify` (pre-filter exit) 18 ms; `git diff pom.xml CLAUDE.md` (lexed) 19 ms; a hit 19 ms; a 400-line (~25 KB) here-document 75 ms. So the hook's own work is ~3–4 ms on top of bash startup.

**Known misses, accepted (the check targets accidental writes):** variables (`f=pom.xml; echo > $f`), `eval`, `bash -c`/`sh -c` strings, `$(…)` and backticks inside double quotes, scripts and interpreters (`python -c`, `node -e`), `find -delete`/`-exec`, `xargs` with paths from stdin, `git apply`, `patch`, `git stash pop`, `git reset --hard`, `curl -o`, `sort -o`, archive extraction, other options that take an output file, `pushd`, a `cd` inside `( … )` leaking out of the subshell, Windows paths with unquoted backslashes (bash would mangle them anyway), `\uXXXX`-escaped characters, symlinks, the PowerShell tool (the matcher is `Bash` only), and `./mvnw spotless:apply`/`verify.sh`, which rewrite guarded files (`config/*.cfg`, `.githooks/*`, `.claude/scripts/**`) without naming them.

**Live check: not observable from this session.** This agent ran in a worktree (`.claude/worktrees/<name>/`) of a session started in the main checkout. The session's project settings, `$CLAUDE_PROJECT_DIR` included, are the main checkout's, which has no such hook yet. Its `Edit(/…)` rules are rooted there too: writes to the worktree's `.claude/hooks/` and `.claude/settings.json` raised no prompt. A probe `echo probe >> config/live-probe.txt` ran without a prompt and was deleted. 
**Live check, after integration (2026-11-29):** in the main checkout, with the hook merged mid-session and no restart, `echo probe >> config/live-probe.txt` and `rm config/live-probe.txt` each raised a confirmation prompt that the human saw. So the file watcher picks up a `PreToolUse` hook added mid-session, and the hook's `ask` fires for the REPL's inner Bash calls in `auto` mode. The probe file was deleted.
