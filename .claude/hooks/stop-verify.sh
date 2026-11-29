#!/usr/bin/env bash
# Stop hook: a session may not end on a tree that fails verify.
# Skips when the agent is already continuing from this hook, or when the
# tree's content (committed or not, .scratch/ aside) is the one last verified
# green. With no stamp at all (fresh clone, after clean) it builds once.
set -u

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
source .claude/scripts/lib/tree-stamp.sh

IFS= read -r -d '' input || true
if [[ $input =~ \"stop_hook_active\"[[:space:]]*:[[:space:]]*true ]]; then
  exit 0
fi

if [[ -f target/verify.stamp && $(<target/verify.stamp) == "$(tree_stamp)" ]]; then
  exit 0
fi

if output=$(bash .claude/scripts/verify.sh 2>&1); then
  exit 0
fi
{
  echo 'verify.sh is red on the current tree. Fix the cause of the errors below, then run bash .claude/scripts/verify.sh until it prints VERIFY: PASS.'
  printf '%s\n' "$output"
} >&2
exit 2
