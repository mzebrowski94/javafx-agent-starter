Type: task
Status: open
Blocked by: 08

# commit-msg hook

## Question

Build the `commit-msg` hook from "Gate set".

- `.githooks/commit-msg`, POSIX sh, LF, executable bit set in the index.
- Installed by `exec-maven-plugin` in the root POM's `validate` phase (`<inherited>false</inherited>`): idempotent `git config core.hooksPath .githooks`.
- The rules and the rejection message from "Gate set". The script takes the message file path, so CI can run it on each commit in a PR range later.
- Done when the hook rejects one bad message per rule with a message that names the rule, and accepts this branch's existing commits, on Windows (Git Bash) at least.
