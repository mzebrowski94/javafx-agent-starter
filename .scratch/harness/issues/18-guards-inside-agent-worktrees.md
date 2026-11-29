Type: task
Status: resolved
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

## Answer

Built on 2026-11-29 on Windows 11 (Git Bash 5.3), JBR 25.0.4.1. `.claude/scripts/verify.sh` prints `VERIFY: PASS`.

**Files:**
- `.claude/hooks/guard-shell-writes.sh` renamed to `.claude/hooks/guard-writes.sh` (`git mv`, still 100755, LF), and extended.
- `.claude/settings.json`: the `PreToolUse` matcher is `Bash|Edit|Write|NotebookEdit` (the exact-list form, not a regex), and the command points at the new name. The allow, ask and deny lists are unchanged.
- `docs/harness.md`: the "Few prose rules, pruned" pointer follows the rename.

**Hook contract for subagents, checked 2026-11-29** against code.claude.com/docs/en/hooks (WebFetch):
- "Hooks from settings files, managed policy settings, and plugins also run inside subagents. When a subagent calls a tool, tool events such as `PreToolUse` and `PostToolUse` fire the same configured hooks as in the main conversation, and the input carries the `agent_id` and `agent_type` common input fields that identify the subagent."
- Worktrees: "`${CLAUDE_PROJECT_DIR}` stays put: it still points at the project root where the session started", and "`cwd` follows Claude: the `cwd` field in the hook's input JSON is the worktree root after Claude enters a worktree". So in an agent worktree the hook reads the main checkout's `settings.json` and sees the worktree as `cwd`, which is the shape the hook now handles.
- Matcher: a value with only letters, digits, `_`, `-`, spaces, `,` and `|` is a list of exact tool names, so `Bash|Edit|Write|NotebookEdit` does not also match other tools. Tool input fields: `file_path` for `Edit` and `Write`, `notebook_path` for `NotebookEdit` (from the tool schemas in this session).

**Decisions taken while building:**
- **A path inside `.claude/worktrees/<name>/` is matched with that prefix stripped** (case-insensitive, like the rest of the matching). Stripping happens in `guarded()`, after the path is made repo-relative, so it covers absolute paths in any form, relative paths seen from a worktree `cwd` or its subdirectories, and `cd` inside the command. `.claude/worktrees/<name>` itself is not guarded (`rm -rf .claude/worktrees/x` stays silent: removing a worktree is cleanup). A `..` that climbs out of a worktree into the main checkout is matched as a main-checkout path (`echo x > ../../../pom.xml` from a worktree root asks for `pom.xml`).
- **Bash asks for both, the file tools only for worktree paths.** The `Edit(/…)` rules already prompt for a main-checkout `Edit`, `Write` or `NotebookEdit`; a second prompt would be noise. The tool comes from `tool_name`; a missing or other name is read as Bash, as before.
- **The reason names the tool and the worktree case:** `This Edit writes to .claude/worktrees/x/CLAUDE.md, which the ask rule Edit(/CLAUDE.md) in .claude/settings.json guards in agent worktrees too.` For Bash the subject stays "This command".
- **Renamed to `guard-writes.sh`** (over keeping `guard-shell-writes.sh`): it now guards file-tool writes too, and the matcher in `settings.json` would otherwise contradict the file name. History before the rename: `git log --follow -- .claude/hooks/guard-writes.sh`.
- **The pre-filter also runs when `cwd` is a worktree root,** so `./mvnw verify` in a worktree still exits before lexing.

**Measurements** (mean of 10 calls, each `printf … | bash hook`, inside bash): an `Edit` hit 31 ms, an `Edit` miss 30 ms, `./mvnw -B -ntp verify` in a worktree (pre-filter) 31 ms, `git diff pom.xml CLAUDE.md` in a worktree (lexed) 31 ms; `printf … | bash -c :` alone 31 ms. The hook's own work is within the noise of starting bash.

**Case table.** 119 cases, all as expected with the new hook. The old hook (`411ad18`) fails 18 of the 19 new `ask` rows (the 19th, `../../../pom.xml` from a worktree, lands in the main checkout), so the runner tells them apart. The first 84 rows rebuild the cases of "Shell writes to guarded paths": its answer names most of its 82 cases but did not save the table, so the named ones plus rows of the same kinds (redirection forms, `cp -t`, `ln`, `install`, `git rm|mv`, `<<-`, subshells) stand in for it. The last 35 rows are this ticket's. Expected `ask` means a `"permissionDecision":"ask"` line on stdout, `-` means no output; both with exit 0. Input and cwd are JSON string bodies (`\\` is one backslash, `\n` a newline); `raw` rows are the whole stdin. Placeholders: `<root>` is the project root in `D:\…` form, `<rootf>` `D:/…`, `<rootp>` `/d/…`, `<rootl>` `d:/…` lowercased; `CLAUDE_PROJECT_DIR` is the root in `D:\…` form.

| Expected | Tool | cwd | Input |
|---|---|---|---|
| ask | Bash | `<root>` | `echo x >> CLAUDE.md` |
| ask | Bash | `<root>` | `sed -i 's/a/b/' config/checkstyle.xml` |
| ask | Bash | `<root>` | `cp x pom.xml` |
| - | Bash | `<root>` | `cat CLAUDE.md` |
| - | Bash | `<root>` | `git diff pom.xml` |
| - | Bash | `<root>` | `./mvnw verify` |
| ask | Bash | `<root>` | `echo x > ./CLAUDE.md` |
| ask | Bash | `<root>` | `echo x > \"<root>\\pom.xml\"` |
| ask | Bash | `<root>` | `echo x > <rootp>/config/a.xml` |
| ask | Bash | `<root>` | `echo x > <rootl>/claude.md` |
| ask | Bash | `<root>` | `cd config && sed -i 's/a/b/' checkstyle.xml` |
| ask | Bash | `<root>` | `cd core; echo x > ../pom.xml` |
| ask | Bash | `<root>` | `echo x \| tee -a .githooks/commit-msg` |
| ask | Bash | `<root>` | `rm -rf config` |
| ask | Bash | `<root>` | `mv .mvn/jvm.config /tmp/` |
| ask | Bash | `<root>` | `cat > config/new.xml <<'EOF'\n<a/>\nEOF` |
| ask | Bash | `<root>` | `ls 2>CLAUDE.md` |
| ask | Bash | `<root>` | `make &>> .gitattributes` |
| ask | Bash | `<root>` | `dd if=/dev/zero of=pom.xml count=1` |
| ask | Bash | `<root>` | `perl -pi -e 's/a/b/' pom.xml` |
| ask | Bash | `<root>` | `sed -Ei 's/a/b/' pom.xml` |
| ask | Bash | `<root>` | `sed -i.bak 's/a/b/' pom.xml` |
| ask | Bash | `<root>` | `sed --in-place=.bak 's/a/b/' pom.xml` |
| ask | Bash | `<root>` | `git -C . restore CLAUDE.md` |
| ask | Bash | `<root>` | `git checkout -- pom.xml` |
| ask | Bash | `<root>` | `touch .claude/skills/x/SKILL.md` |
| ask | Bash | `<root>` | `echo {} > .claude/settings.json` |
| ask | Bash | `<root>` | `FOO=1 sudo -E cp a b pom.xml` |
| ask | Bash | `<root>` | `> CLAUDE.md` |
| ask | Bash | `<root>` | `rm *` |
| ask | Bash | `<root>` | `rm -f *.md` |
| ask | raw | - | `{"tool_name" : "Bash", "tool_input" : {"command" : "echo x >> CLAUDE.md"}}` |
| ask | Bash | `<root>` | `echo x >\| pom.xml` |
| ask | Bash | `<root>` | `cat x <> pom.xml` |
| ask | Bash | `<root>` | `echo x >&CLAUDE.md` |
| ask | Bash | `<root>` | `echo x>pom.xml` |
| ask | Bash | `<root>` | `echo x > 'CLAUDE.md'` |
| ask | Bash | `<root>` | `echo x > \"CLAUDE.md\"` |
| ask | Bash | `<root>` | `true && echo x > CLAUDE.md` |
| ask | Bash | `<root>` | `(echo x > CLAUDE.md)` |
| ask | Bash | `<root>` | `echo x > <rootf>/pom.xml` |
| ask | Bash | `<root>` | `cp -t config a.xml` |
| ask | Bash | `<root>` | `ln -s x pom.xml` |
| ask | Bash | `<root>` | `install x pom.xml` |
| ask | Bash | `<root>` | `git rm CLAUDE.md` |
| ask | Bash | `<root>` | `git mv CLAUDE.md x.md` |
| ask | Bash | `<root>` | `rmdir .mvn` |
| ask | Bash | `<root>` | `chmod +x .githooks/commit-msg` |
| ask | Bash | `<root>` | `truncate -s 0 pom.xml` |
| ask | Bash | `<root>` | `time cp a pom.xml` |
| ask | Bash | `<root>` | `cat <<-EOF > pom.xml\n\tx\n\tEOF` |
| ask | Bash | `<root>` | `tee config/a.xml < x` |
| ask | Bash | `<root>` | `echo x > .mvn/wrapper/x` |
| - | Bash | `<root>` | `bash .claude/scripts/verify.sh` |
| - | Bash | `<root>` | `./mvnw spotless:apply` |
| - | Bash | `<root>` | `cat pom.xml > /tmp/x` |
| - | Bash | `<root>` | `grep x pom.xml 2>/dev/null \| head` |
| - | Bash | `<root>` | `cp pom.xml /tmp/pom.bak` |
| - | Bash | `<root>` | `echo \"a > CLAUDE.md\"` |
| - | Bash | `<root>` | `cd core; echo x > pom.xml` |
| - | Bash | `<root>` | `rm -rf target/*` |
| - | Bash | `<root>` | `cat > notes.txt <<EOF\n> pom.xml\nEOF` |
| - | Bash | `<root>` | `# echo x > CLAUDE.md` |
| - | Bash | `<root>` | `sed -n 1p pom.xml` |
| - | Bash | `<root>` | `sed 's/a/b/' pom.xml > out.txt` |
| - | Bash | `<root>` | `sed -i -f config/x.sed notes.txt` |
| - | Bash | `<root>` | `git log -- pom.xml` |
| - | Bash | `<root>` | `git checkout main` |
| - | Bash | `<root>` | `echo {} > .claude/settings.local.json` |
| - | Bash | `<root>` | `printf x > core/pom.xml` |
| - | Bash | `<root>` | `ls config/ > out.txt` |
| - | Bash | `<root>` | `echo x >&2` |
| - | Bash | `C:\\tmp` | `echo x > pom.xml` |
| - | Bash | `<root>` | `cat < pom.xml` |
| - | Bash | `<root>` | `diff pom.xml x 2>&1` |
| - | Bash | `<root>` | `cp CLAUDE.md /tmp/` |
| - | Bash | `<root>` | `git add pom.xml` |
| - | Bash | `<root>` | `echo 'x > pom.xml'` |
| - | Bash | `<root>` | `git status` |
| - | raw | - |  |
| - | raw | - | `garbage` |
| - | raw | - | `{"tool_name":"Bash","tool_input":{"description":"x"}}` |
| - | raw | - | `{"tool_name":"Bash","tool_input":{"command":"echo x >> CLAUDE.md` |
| - | Bash | `<root>` | `echo \"x > CLAUDE.md` |
| ask | Edit | `<root>\\.claude\\worktrees\\x` | `<root>\\.claude\\worktrees\\x\\CLAUDE.md` |
| ask | Write | `<root>\\.claude\\worktrees\\x` | `<root>\\.claude\\worktrees\\x\\config\\a.xml` |
| ask | Bash | `<root>\\.claude\\worktrees\\x` | `echo x >> pom.xml` |
| ask | Edit | `<root>\\.claude\\worktrees\\x` | `<rootf>/.claude/worktrees/x/.claude/settings.json` |
| ask | Write | `<root>\\.claude\\worktrees\\x` | `<rootf>/.claude/worktrees/x/.claude/hooks/new.sh` |
| ask | NotebookEdit | `<root>\\.claude\\worktrees\\x` | `<root>\\.claude\\worktrees\\x\\config\\n.ipynb` |
| ask | Edit | `<root>\\.claude\\worktrees\\x` | `<rootl>/.claude/WORKTREES/x/claude.md` |
| ask | Write | `<root>\\.claude\\worktrees\\x` | `CLAUDE.md` |
| ask | Edit | - | `<root>\\.claude\\worktrees\\x\\.mvn\\jvm.config` |
| ask | Bash | `<root>\\.claude\\worktrees\\x` | `sed -i 's/a/b/' config/checkstyle.xml` |
| ask | Bash | `<root>\\.claude\\worktrees\\x` | `cd core && echo x > ../pom.xml` |
| ask | Bash | `<root>\\.claude\\worktrees\\x` | `rm -rf .mvn` |
| ask | Bash | `<root>\\.claude\\worktrees\\x` | `git checkout -- CLAUDE.md` |
| ask | Bash | `<root>\\.claude\\worktrees\\x` | `rm *` |
| ask | Bash | `<root>\\.claude\\worktrees\\x\\core` | `echo x > ../pom.xml` |
| ask | Bash | `<root>\\.claude\\worktrees\\x` | `echo x > ../../../pom.xml` |
| ask | Bash | `<root>` | `echo x > .claude/worktrees/x/pom.xml` |
| ask | Bash | `<root>` | `cp a <rootf>/.claude/worktrees/x/CLAUDE.md` |
| ask | Bash | `<root>\\.claude\\worktrees\\x` | `echo x > \"<root>\\.claude\\worktrees\\x\\.gitattributes\"` |
| - | Edit | `<root>` | `<root>\\CLAUDE.md` |
| - | Write | `<root>` | `<root>\\config\\a.xml` |
| - | NotebookEdit | `<root>` | `<root>\\config\\n.ipynb` |
| - | Edit | `<root>\\.claude\\worktrees\\x` | `<root>\\.claude\\worktrees\\x\\core\\src\\Foo.java` |
| - | Edit | `<root>\\.claude\\worktrees\\x` | `<root>\\.claude\\worktrees\\x\\.claude\\settings.local.json` |
| - | Edit | `<root>\\.claude\\worktrees\\x` | `C:\\tmp\\CLAUDE.md` |
| - | Edit | `<root>` | `<root>\\.claude\\worktrees\\CLAUDE.md` |
| - | Write | `<root>` | `CLAUDE.md` |
| - | raw | - | `{"tool_name":"Edit","tool_input":{"old_string":"a","new_string":"b"}}` |
| - | Bash | `<root>\\.claude\\worktrees\\x` | `cat CLAUDE.md` |
| - | Bash | `<root>\\.claude\\worktrees\\x` | `./mvnw verify` |
| - | Bash | `<root>\\.claude\\worktrees\\x` | `bash .claude/scripts/verify.sh` |
| - | Bash | `<root>\\.claude\\worktrees\\x` | `echo x > .claude/settings.local.json` |
| - | Bash | `<root>\\.claude\\worktrees\\x\\core` | `echo x > pom.xml` |
| - | Bash | `<root>\\.claude\\worktrees\\x` | `git diff pom.xml` |
| - | Bash | `<root>` | `rm -rf .claude/worktrees/x` |

**Runner.** Save it as `target/guard-cases.sh`, run `bash target/guard-cases.sh .scratch/harness/issues/18-guards-inside-agent-worktrees.md` from the repo root. It reads the first table headed `| Expected | Tool | cwd | Input |` in the file, and builds each input the way Claude Code sends it.

```bash
#!/usr/bin/env bash
# Pipes each row of the case table in markdown file $1 into the hook $2
# (default .claude/hooks/guard-writes.sh) and prints the mismatches.
# Run from the repo root in Git Bash. Placeholders: <root> D:\\... (JSON-escaped),
# <rootf> D:/..., <rootp> /d/..., <rootl> d:/... lowercased. Tool "raw": the
# input is the whole stdin; otherwise it is a JSON string body.
set -u
table=$1 hook=${2:-.claude/hooks/guard-writes.sh}
bt=$'\x60' bsl='\'
fwd=$(pwd -W)
win=${fwd//\//$bsl}
jwin=${win//"$bsl"/"$bsl$bsl"}
posix=$(pwd)
lower=${fwd,,}
export CLAUDE_PROJECT_DIR=$win
sub() {
  s=${1//<root>/$jwin}
  s=${s//<rootf>/$fwd}
  s=${s//<rootp>/$posix}
  s=${s//<rootl>/$lower}
}
unwrap() {
  s=${1#"$bt"}
  s=${s%"$bt"}
  s=${s//$'\x01'/|}
}
pass=0 fail=0 in=0
while IFS= read -r line; do
  line=${line%$'\r'}
  if [[ $line == '| Expected | Tool | cwd | Input |' ]]; then in=1; continue; fi
  (( in )) || continue
  [[ $line == '|'* ]] || break
  [[ $line == '|---'* ]] && continue
  row=${line//"$bsl|"/$'\x01'}
  row=${row#| }
  row=${row% |}
  row=${row%|}
  IFS=$'\x02' read -r exp tool cwd input <<<"${row// | /$'\x02'}"
  input=${input% }
  unwrap "$cwd"; sub "$s"; cwd=$s
  unwrap "$input"; sub "$s"; input=$s
  c=''
  [[ $cwd == - ]] || c="\"cwd\":\"$cwd\","
  head="{\"session_id\":\"s\",\"transcript_path\":\"C:\\\\t.jsonl\",$c\"permission_mode\":\"default\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"$tool\",\"tool_input\":"
  case $tool in
    raw) json=$input ;;
    Bash) json="$head{\"command\":\"$input\",\"description\":\"d\"}}" ;;
    Edit) json="$head{\"file_path\":\"$input\",\"old_string\":\"a\",\"new_string\":\"b\"}}" ;;
    Write) json="$head{\"file_path\":\"$input\",\"content\":\"x\"}}" ;;
    NotebookEdit) json="$head{\"notebook_path\":\"$input\",\"new_source\":\"x\"}}" ;;
  esac
  out=$(printf '%s' "$json" | bash "$hook")
  rc=$?
  if [[ -z $out ]]; then got=-; elif [[ $out == *'"permissionDecision":"ask"'* ]]; then got=ask; else got="? $out"; fi
  if [[ $got == "$exp" && $rc == 0 ]]; then
    (( pass++ ))
  else
    (( fail++ ))
    printf 'MISMATCH expected %s got %s (exit %s): %s %s\n' "$exp" "$got" "$rc" "$tool" "$line"
  fi
done <"$table"
printf 'pass %d fail %d\n' "$pass" "$fail"
```

**Live check, after integration (2026-11-29):** from the main session, with the new hook merged mid-session and no restart, a `Write` of `.claude/worktrees/<agent>/config/live-probe.txt` and a Bash `rm` of the same file each raised a confirmation prompt that the human saw. No `Edit(/…)` rule matches a worktree path, so both prompts came from the hook. Not observed: the same calls made by a subagent itself.

**Not verified:**
- **A hook `ask` on a file tool in `acceptEdits` or `auto` mode.** The docs say a hook can "force a prompt"; whether a mode that auto-accepts edits still shows it was not tested.
- **Linux/macOS.** Only Git Bash on Windows was run. The new code uses no forks or platform paths, so the WSL result of "CI specifics" should carry over.
- **Still missed:** the PowerShell tool (not in the matcher), `MultiEdit` (no such tool in this session), and every known miss listed in "Shell writes to guarded paths".
