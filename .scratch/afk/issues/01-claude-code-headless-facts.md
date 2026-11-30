Type: research
Status: resolved

# Claude Code headless facts

## Question

What does Claude Code do when it runs unattended (`claude -p`) on native Windows 11 for this repo? In particular: what happens to `ask` rules and to `ask` answers from hooks; which permission modes exist; how settings layer; what run limits and machine-readable output exist; whether hooks, skills and `CLAUDE.md` load; worktree support; sandboxing on Windows; built-ins for long unattended work.

## Answer

Checked on 2026-11-30 against code.claude.com/docs by a subagent; the source page follows each fact. "Inferred" marks what the docs imply but do not state.

**Prompts in `-p`.** A call that would prompt is denied, not left hanging, unless an MCP `--permission-prompt-tool` approves it (headless, permissions). Explicit `permissions.ask` matches prompt in every mode, `bypassPermissions` included (permission-modes), so in `-p` they are denied. A PreToolUse hook answering `ask` is denied by the same rule (inferred; "Build AFK mode" checks it). `--permission-prompts none` (per run) and `permissions.denyInsteadOfPrompting` (persistent, v2.1.259+) make the denial explicit (headless).

**Modes.** `default` (alias `manual`), `acceptEdits`, `plan`, `auto`, `dontAsk` and `bypassPermissions` (cli-reference). Deny rules block in every mode. `dontAsk` denies everything not pre-allowed, explicit `ask` matches included, though read-only actions still run. `auto` has a classifier review each action, is available on all plans with Opus 4.6+, Sonnet 4.6+, Haiku 5.5 or Fable models, and works with `-p`. Since v2.1.302 a `-p` run with no mode starts in `default` (permission-modes).

**Layering.** `--settings <file>` adds to the project settings, with lists merged. Rules are checked deny, then ask, then allow, and the first match wins. Deny wins across all scopes, and a hook's `allow` cannot override an `ask` or `deny` rule (permissions). `-p` skips the workspace trust dialog, so the repo's hooks run (headless, hooks).

**Limits and output.** `--max-turns N` (print mode only) and `--max-budget-usd N`, a client-side estimate that may overshoot by one response, with subagents counted (cli-reference). `--output-format json` returns `result`, `session_id` and `total_cost_usd` (headless). Result subtypes are `success`, `error_max_turns`, `error_max_budget_usd` and `error_during_execution`, with `num_turns` (agent-sdk/agent-loop). Exit code 0 on success, non-zero otherwise (headless).

**Hooks, skills, `CLAUDE.md`.** All load in `-p` as in an interactive session, unless `--bare` is passed (headless). Stop exit 2 feeds stderr back to Claude, at most 8 times in a row (hooks). `claude -p "/skill args"` runs the skill, and `disable-model-invocation: true` still allows that (skills).

**Worktrees.** `claude -w <name>` creates `.claude/worktrees/<name>` on branch `worktree-<name>`, also in `-p`. `-p` never cleans it up. Edits to the main checkout are blocked from a worktree session (worktrees).

**Sandbox.** macOS, Linux and WSL2 only. On native Windows commands run unsandboxed (sandboxing). Where it runs, writes are limited to the working directory, temp and added directories, and network goes through a domain allowlist that starts empty. It does not cover file tools, MCP servers or hooks.

**Built-ins for long work.** `claude --bg` runs a background session on the local machine. It cannot combine with `-p`, and a permission question shows as "Needs input". Routines run in the cloud on a fresh clone at most hourly. `/loop` is session-scoped and suits polling, not a queue (agent-view, scheduled-tasks, routines). None replaces a local script that loops over `claude -p`.
