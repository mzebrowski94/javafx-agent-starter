Type: task
Status: open

# Resume an interrupted AFK ticket

## Question

Does an AFK run pick an interrupted ticket up where it stopped? "Build AFK mode" built the resume (`afk.sh` writes a `Session:` line beside `Status: claimed` and resumes that session with `claude -p --resume`), but its first run ended in about two minutes, before the human could interrupt it. Check it on a real run: close the terminal mid-ticket, once the worktree shows a diff and before the ticket's commit; look for a `claude.exe` still running; then ask for the same AFK run again.

Done when this ticket records whether `/afk` reported the ticket as interrupted, whether the resumed session went on from its diff instead of restarting, whether a `claude -p` outlived the terminal (and so whether the lock in `afk.sh` is enough), and what the resumed ticket cost against `--max-budget-usd 5`.
