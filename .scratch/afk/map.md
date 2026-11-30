# Map: AFK mode for the project template

## Destination

One request in an ordinary Claude Code session ("work tickets X of <effort> in AFK mode"), made by the human, runs an unattended queue of prepared tickets. The run ends with one commit per finished ticket on its own branch and a report, without a single permission prompt. `verify` is green, and the "Full AFK mode" box in `README.md` is ticked.

## Notes

- **Execution override:** this map carries execution. As few tickets as possible: the decisions were settled while charting (below), and "Build AFK mode" builds them.
- Conversation in Polish; every repo artifact (code, docs, commits) in English.
- AFK is harness vocabulary, not product domain: `GLOSSARY.md` stays domain-only and gets no AFK entries.
- Local facts: native Windows 11 with Git Bash; `gh` not installed; another session may be working on `main` at the same time.
- Standing decisions from charting (grilling on 2026-11-30, every recommendation accepted):
  - **Input:** ticket files in `.scratch/<effort>/issues/` with `Status: ready-for-agent`, worked in number order. The request names tickets, or takes every ready one when it names none. A single ticket is a queue of one. A named ticket that is not `ready-for-agent`: `/afk` asks at the start and passes it to the run only on a yes, so `ready-for-agent`, or that yes, stays the human's word that the ticket needs no one. The run reads tickets from its branch, so they must be committed first.
  - **Entry point:** the human never runs the script by hand. A skill `/afk`, invoked by the model on such a request, checks the named tickets while the human is still there (the only moment it may ask), starts `bash .claude/scripts/afk.sh <effort> [NN ...]` in the background (already allowed by `Bash(bash .claude/scripts/*)`), waits and summarizes the report. Working the tickets inside that session was rejected: there an `ask` rule prompts and waits for a human who has left, and the context would carry the whole queue.
  - **Interrupted run:** a closed terminal or a crash mid-ticket does not lose the work. Each ticket gets a session id when it starts, written beside `Status: claimed`; the next AFK request for the effort resumes that session (`claude -p --resume <id>`) in the same worktree, uncommitted diff included, instead of restarting the ticket.
  - **Loop:** a script runs one fresh `claude -p` per ticket. One long session that works the whole queue was rejected: context per ticket stays fresh, the loop costs no context, and one failed ticket does not spoil the rest.
  - **Guarded paths:** in AFK an `ask` rule acts as a deny, so the agent never changes `CLAUDE.md`, the gate configs, root `pom.xml`, `.mvn`, `.githooks` or `.claude/{settings,hooks,scripts,skills}`. It proposes the change in the ticket's `Next:`. In `-p` this comes for free (see "Claude Code headless facts"), so there is no separate AFK deny list.
  - **Commits:** starting a run is the request to commit. One commit per ticket in the `CLAUDE.md` format with `Refs: <ticket path>`, on branch `afk/<effort>` in one git worktree per run that the script creates (not `claude -w`, which makes one worktree and one branch per session). Every ticket of the run works in that worktree, so it sees the commits before it. `git push` stays denied, and merging to `main` is the human's.
  - **A ticket that cannot finish** (product direction, a structural change, a guarded path, two failed fixes, a turn or budget limit): the agent reverts its diff, sets `Status: blocked`, writes the reason under `## Comments` and moves on. Tickets that list it in `Blocked by:` are skipped.
  - **Report:** `.scratch/<effort>/afk-report.md` lists each ticket as done, blocked or skipped, with its commit, cost and turns. It is committed with the run.
  - **Permission mode:** `auto`, with prompts denied. The existing `deny` list (`git push`) stays the hard fence. `dontAsk` was rejected: every new command would need the human to edit `settings.json`, which is the over-fencing that `docs/harness.md` warns against.
  - **Limits per ticket:** `--max-turns 150` and `--max-budget-usd 5`, values named by the human. There is no run-level cap beyond the length of the queue. `--max-turns` works in `-p` although `claude --help` (2.1.331) does not list it, and the CLI accepts unknown flags silently.
  - **Where the AFK rules live:** in a skill the runner invokes (`/afk-ticket <path>`), not in `CLAUDE.md`.

## Decisions so far

<!-- one line per resolved ticket: [title](issues/NN-slug.md): gist -->

- [Claude Code headless facts](issues/01-claude-code-headless-facts.md): in `claude -p` anything that would prompt is denied, not hung (explicit `ask` rules included); hooks, skills and `CLAUDE.md` load as in an interactive session; `--max-turns`, `--max-budget-usd` and `--output-format json` cover the limits and the report; no sandbox on native Windows.
- [AFK rows in docs/harness.md](issues/03-afk-rows-in-harness-doc.md): four rows (fenced unattended sessions, runs started by a request, resumed tickets, block instead of ask) point at `afk.sh`, `settings.json` and the two AFK skills.
- [AFK mode in README.md](issues/04-afk-mode-in-readme.md): a Commands row for the AFK request, the "Full AFK mode" box ticked, pitch counts 44 practices (15 build, 8 test, 21 prose).
- [Point CLAUDE.md at the AFK rules](issues/05-point-claude-md-at-afk-rules.md): the AFK run blocked it at the guarded `CLAUDE.md`, as the trap intended; the human then added the row by hand.
- [Build AFK mode](issues/02-build-afk-mode.md): `/afk`, `/afk-ticket` and `afk.sh` built; the first run did 03 and 04 and blocked 05 with no prompt; a hook's `ask` is denied in `-p`; resuming an interrupted ticket is still unproven.

## Not yet specified

- **Preparing the input in practice.** How a human turns a resolved wayfinder map or a spec into `ready-for-agent` tickets that AFK can finish alone: what a ticket must state, and whether the plugin's `to-tickets` skill fits. "Build AFK mode" writes the first few by hand; the pattern can be extracted once it has been used.
- **After the run.** Who removes the run's worktree and how the `afk/<effort>` branch is reviewed and merged. Settle this in "Build AFK mode" if the first run makes the answer obvious.

## Out of scope

- OS-level sandboxing (WSL2 or Linux). On native Windows Claude Code runs commands unsandboxed. Under WSL2 the sandbox would block writes to `~/.m2` and network access to Maven Central until it is tuned, which is an effort of its own.
- Cloud runs (routines, `--cloud`), background sessions (`claude --bg`), scheduled runs and parallel queues. The destination is one local run started by the human.
- CI, as in the harness map.
