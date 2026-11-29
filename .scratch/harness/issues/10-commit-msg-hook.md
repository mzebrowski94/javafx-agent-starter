Type: task
Status: resolved
Blocked by: 08

# commit-msg hook

## Question

Build the `commit-msg` hook from "Gate set".

- `.githooks/commit-msg`, POSIX sh, LF, executable bit set in the index.
- Installed by `exec-maven-plugin` in the root POM's `validate` phase (`<inherited>false</inherited>`): idempotent `git config core.hooksPath .githooks`.
- The rules and the rejection message from "Gate set". The script takes the message file path, so CI can run it on each commit in a PR range later.
- Done when the hook rejects one bad message per rule with a message that names the rule, and accepts this branch's existing commits, on Windows (Git Bash) at least.

## Answer

Built on 2026-11-29 on Windows 11 (Git Bash, Git 2.55.0.windows.5), JBR 25.0.4.1. `verify.sh` prints `VERIFY: PASS`. Files: `.githooks/commit-msg` (mode `100755` and LF in the index), and an `exec-maven-plugin` execution `install-git-hooks` in the root `pom.xml` (`validate`, `<inherited>false</inherited>`, version 3.7.0 from `pluginManagement`), which runs `git config core.hooksPath .githooks` from the root.

**Decisions taken while building:**
- **Git-generated messages pass unchecked:** `Merge `, `Revert "`, `Reapply "`, `fixup! `, `squash! ` and `amend! `. `amend!` (from `git commit --fixup=amend:`) and `Reapply "` (Git 2.43+ names the revert of a revert that way) join the list from "Gate set". Rejected: checking them against the format, which would reject a human's `git merge` and every revert git writes. The autosquash markers are folded away by `rebase --autosquash` before history is published. Whether CI rejects an unsquashed one in a PR range belongs to "CI specifics".
- **The hook checks what git commits, not the raw file.** It drops CRs, everything below the `commit -v` scissors line, and comment lines, and then normalizes through `git stripspace --strip-comments` (which honours `core.commentChar`). Git runs `commit-msg` before its own cleanup, so the file still holds the editor's `#` lines. Side effect: with `git commit -F` or `-m`, git keeps `#` lines (cleanup mode `whitespace`), but the hook ignores them.
- **The trailer block is the last paragraph when every line in it is `Key: value` or an indented continuation line** (git's folding). Its keys must be `Decision`, `Config-Key`, `Refs` or `Co-Authored-By`, each with a value. A message with no trailers passes, because empty trailers are omitted. An allowed trailer anywhere else (glued to the Why without a blank line, or in a middle paragraph) is its own rejection: "trailers must form the last paragraph".
- **The 72-character limit applies to the summary** (after `type(scope): `), as "Gate set" says, not to the whole header. It counts characters, not bytes (UTF-8 continuation bytes are not counted), so a Polish `ż` counts once.
- **`Decision:` values are not checked for `(over …)`.** "Gate set" does not list that rule, and `24e1a66` has two `Decision:` trailers without one.
- **Exit codes:** 0 pass, 1 a rule is broken (message on stderr), 2 usage error or internal failure (no file, an `awk` failure). A broken hook therefore blocks the commit instead of passing it silently.
- **Not built:** the `Config-Key:` rule for `*.properties` diffs. It is deferred to the first config key ("Gate set").

**Rules and rejection messages.** Every rejection is one line, `commit-msg: <rule>; got: '<offending line>'` (or `got: nothing`), followed by the format template, the type and scope sets, and "Fix the message and commit again; do not skip the hook with --no-verify." One probe per rule, all rejected with exit 1:

| Rule | Probe | Message |
|---|---|---|
| header shape and type | `Added stuff.`, `feature(core): add x`, `fix(core):add x`, an empty message | `header must be '<type>(<scope>): <summary>'; type is one of feat\|fix\|refactor\|test\|build\|docs\|chore` |
| scope | `fix(dashboard): add x`, `fix(): add x` | `scope must be one of harness\|core\|viewmodel\|ui\|architecture; omit '(<scope>)' when none fits` |
| summary length | 73 × `a`, 73 × `ż` | `summary must be at most 72 characters, is 73` |
| no period | `fix: add x.` | `summary must not end with a period` |
| line 2 blank | body on line 2 | `line 2 must be blank` |
| Why body | header only; header plus trailers only | `a Why body (1-3 sentences: the problem or cause; what the diff cannot show) must follow the header, before the trailers` |
| trailer keys | `Signed-off-by: z`; `Refs:` with no value | `the last paragraph may hold only Decision:, Config-Key:, Refs: and Co-Authored-By: trailers, each with a value` |
| trailer placement | `Refs:` glued to the Why; `Refs:` in a middle paragraph | `trailers must form the last paragraph, separated from the Why body by a blank line` |

Accepted: a full message with trailers, one with no trailers and two Why paragraphs, a folded `Decision:`, one with `#` lines and a scissors section, one in CRLF, a 72 × `ż` summary, and all six git-generated prefixes.

**Existing history:** each of the 12 commits from `24e1a66` (the charting commit, inclusive) to `dab4aa8` passes when its `git log -1 --format=%B` is fed to the hook. This ticket's own commit went through the installed hook.

**Facts for later tickets:**
- **`core.hooksPath` is shared by every worktree.** Written from a linked worktree, it lands in the common `.git/config`. The relative value `.githooks` resolves per worktree, so each one runs its own branch's hook, and a worktree whose branch has no `.githooks/` runs none.
- **The repo has `core.filemode=false`,** so only `git update-index --chmod=+x` sets the executable bit. Editing the file in place keeps the index mode.
- The hook needs `sh`, `sed`, `awk`, `tr`, `wc` and `git` on PATH. It takes about 0.23 s per message on Windows (process start-up of Git Bash).
- The install needs `git` on PATH and a git checkout. Outside a repository `git config` fails, and so does `validate`. In plain build output the execution prints only its `--- exec:3.7.0:exec (install-git-hooks)` header line.
- The scope set and the format template are copied into `.githooks/commit-msg`. A new Maven module, or a change of the format in `CLAUDE.md` ("Agent docs"), means editing the hook too.
- During this build, the shared config once held the absolute value `D:\Projekty\Project-F\.githooks`, written by another session between two of my builds. The next `validate` rewrote it to `.githooks`.

**Not verified:**
- Linux and macOS (`/bin/sh` as dash, BSD `awk`/`tr`/`wc`). Only POSIX features are used.
- Whether two builds in parallel worktrees can collide on `.git/config.lock` ("could not lock config file"), and whether `git config` rewrites the file when the value is unchanged. My probe of this was refused by the auto-mode classifier, because it would have rewritten the shared git config outside a build.
- A non-default `core.commentChar`, and commits made from an IDE's commit dialog.
