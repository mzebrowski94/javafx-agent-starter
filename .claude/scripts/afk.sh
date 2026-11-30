#!/usr/bin/env bash
# The AFK runner the /afk skill starts. Works the tickets of one wayfinder
# effort with nobody present, each in a fresh "claude -p /afk-ticket <path>",
# all in the worktree .claude/worktrees/afk-<effort> on branch afk/<effort>,
# which it creates from HEAD or reuses. Prints one line per ticket, then
# appends the run to .scratch/<effort>/afk-report.md there and commits it.
# Usage: afk.sh <effort> [NN ...]
#   NN ...  the tickets to work, in number order; without them, every ticket
#           with Status: ready-for-agent. Resolved, blocked and claimed
#           tickets, and tickets whose Blocked by: is not resolved, are skipped.
# A ticket left claimed with a Session: line was interrupted: it is resumed
# first, in its own session, its uncommitted diff included. A ticket whose
# session ends without resolving it is blocked here: its diff goes to a stash
# outside .scratch/, the reason to its ## Comments.
set -u

max_turns=150
max_budget_usd=5

usage='usage: afk.sh <effort> [NN ...]'
(( $# )) || { echo "$usage" >&2; exit 2; }
effort=$1
shift
numbers=()
for n in "$@"; do
  [[ $n =~ ^[0-9]+$ ]] || { echo "$usage" >&2; exit 2; }
  numbers+=("$(printf '%02d' "$((10#$n))")")
done

cd "$(git rev-parse --show-toplevel)" || exit 1
branch=afk/$effort
wt=.claude/worktrees/afk-$effort
if [[ ! -d $wt ]]; then
  if git show-ref --verify --quiet "refs/heads/$branch"; then
    git worktree add -q "$wt" "$branch" || exit 1
  else
    git worktree add -q -b "$branch" "$wt" HEAD || exit 1
  fi
fi
cd "$wt" || exit 1
dir=.scratch/$effort
[[ -f $dir/map.md ]] || { echo "afk: $wt has no $dir/map.md; commit the effort first" >&2; exit 1; }

# One run per worktree at a time; a lock whose process is gone is taken over.
lock=$(git rev-parse --git-dir)/afk.lock
if ! mkdir "$lock" 2>/dev/null; then
  pid=$(cat "$lock/pid" 2>/dev/null)
  if [[ -n $pid ]] && kill -0 "$pid" 2>/dev/null; then
    echo "afk: another run (pid $pid) is working $wt" >&2
    exit 1
  fi
fi
echo $$ >"$lock/pid"
trap 'rm -rf "$lock"' EXIT

mkdir -p target/afk
msg=target/afk/commit-msg.txt
rows=()

# The value of the "<key>: " line $2 in the header of ticket $1 (above its first heading).
field() {
  sed -n -e '/^#/q' -e "s/^$2: *//p" "$1" | tr -d '\r' | head -n 1
}

# Sets header line $2 of ticket $1 to $3, adding it below Status: when missing.
set_field() {
  if [[ -n $(sed -n -e '/^#/q' -e "/^$2:/p" "$1") ]]; then
    sed -i "1,/^#/s/^$2:.*/$2: $3/" "$1"
  else
    sed -i "1,/^#/s/^Status:.*/&\n$2: $3/" "$1"
  fi
}

# Appends bullet $2 under ## Comments at the end of ticket $1.
comment() {
  grep -q '^## Comments' "$1" || printf '\n## Comments\n\n' >>"$1"
  printf -- '- %s\n' "$2" >>"$1"
}

# The scalar value of top-level key $1 in the claude -p JSON result file $2.
json_field() {
  grep -o "\"$1\":[^,}]*" "$2" 2>/dev/null | head -n 1 | sed -e "s/^\"$1\"://" -e 's/^"//' -e 's/"$//'
}

ticket_of() {
  local f=("$dir"/issues/"$1"-*.md)
  [[ -f ${f[0]} ]] && echo "${f[0]}"
}

# A random version-4 UUID; Git Bash has no /proc/sys/kernel/random/uuid.
uuid() {
  printf '%04x%04x-%04x-4%03x-%04x-%04x%04x%04x\n' $RANDOM $RANDOM $RANDOM \
    $((RANDOM & 0xfff)) $(((RANDOM & 0x3fff) | 0x8000)) $RANDOM $RANDOM $RANDOM
}

# Stashes every change outside .scratch/ under message $1; fails when there is none.
set_aside() {
  [[ -n $(git status --porcelain -- . ':(exclude).scratch') ]] || return 1
  git stash push -q --include-untracked -m "$1" -- . ':(exclude).scratch'
}

# Commits paths $2... with message $1.
commit() {
  printf '%s\n' "$1" >"$msg"
  git add -- "${@:2}" && git commit -q -F "$msg" -- "${@:2}"
}

# Runs ticket $1 in session $2, resuming it when $3 is 1; output to file $4.
run_claude() {
  local session=(--session-id "$2")
  (( $3 )) && session=(--resume "$2")
  env -u CLAUDE_PROJECT_DIR claude -p "/afk-ticket $1" "${session[@]}" \
    --permission-mode auto --permission-prompts none \
    --max-turns "$max_turns" --max-budget-usd "$max_budget_usd" \
    --output-format json </dev/null >"$4" 2>"$4.err"
}

work() {
  local t=$1 name status id resume=0 b bt start out subtype cost turns note='' why
  name=${t##*/}
  name=${name%.md}
  status=$(field "$t" Status)
  id=$(field "$t" Session)
  if [[ $status == claimed && -n $id ]]; then
    resume=1
  else
    case $status in
      resolved | blocked | claimed)
        rows+=("| $name | skipped | - | - | - | Status: $status |")
        return
        ;;
    esac
    for b in $(field "$t" 'Blocked by' | grep -o '[0-9]\+'); do
      bt=$(ticket_of "$(printf '%02d' "$((10#$b))")")
      if [[ -z $bt || $(field "$bt" Status) != resolved ]]; then
        rows+=("| $name | skipped | - | - | - | blocked by $b |")
        return
      fi
    done
    set_aside "afk leftovers before $t"
    id=$(uuid)
    set_field "$t" Status claimed
    set_field "$t" Session "$id"
  fi

  start=$(git rev-parse HEAD)
  out=target/afk/$name.json
  echo "afk: $name $( ((resume)) && echo resumed || echo started)"
  run_claude "$t" "$id" "$resume" "$out"
  if (( resume )) && ! grep -q '"type":"result"' "$out"; then
    # The interrupted session was never saved: start the ticket in a new one.
    id=$(uuid)
    set_field "$t" Session "$id"
    run_claude "$t" "$id" 0 "$out"
  fi
  subtype=$(json_field subtype "$out")
  cost=$(json_field total_cost_usd "$out")
  [[ $cost =~ ^[0-9.eE+-]+$ ]] && cost=$(LC_NUMERIC=C printf '%.2f' "$cost")
  turns=$(json_field num_turns "$out")
  status=$(field "$t" Status)

  if [[ $status == resolved && $(git rev-parse HEAD) != "$start" ]]; then
    set_aside "afk leftovers after $t" && note='uncommitted leftovers stashed'
    rows+=("| $name | done | $(git log -1 --format=%h) | ${cost:--} | ${turns:--} | $note |")
    echo "afk: $name done"
    return
  fi

  if [[ $status == blocked ]]; then
    why='The AFK session blocked the ticket but did not commit it.'
    note='reason in ## Comments'
  else
    why="The AFK session ended (${subtype:-no result}, ${turns:-?} turns) without a commit that resolves the ticket, so the runner blocked it."
    note="session ended: ${subtype:-no result}"
    set_field "$t" Status blocked
    comment "$t" "$(date +%F), AFK runner: blocked. $why Its output is in $wt/$out."
  fi
  if set_aside "afk blocked: $t"; then
    comment "$t" "$(date +%F), AFK runner: the diff is in the stash \"afk blocked: $t\"."
  fi
  if [[ -n $(git status --porcelain -- "$t") ]]; then
    commit "chore: block ticket ${name%%-*} of $effort in an AFK run

$why

Refs: $t" "$t"
  fi
  rows+=("| $name | blocked | $(git log -1 --format=%h) | ${cost:--} | ${turns:--} | $note |")
  echo "afk: $name blocked"
}

queue=()
for t in "$dir"/issues/[0-9][0-9]-*.md; do
  [[ -f $t && $(field "$t" Status) == claimed && -n $(field "$t" Session) ]] && queue+=("$t")
done
if (( ${#numbers[@]} )); then
  for n in $(printf '%s\n' "${numbers[@]}" | sort -u); do
    t=$(ticket_of "$n") || { rows+=("| $n | skipped | - | - | - | no such ticket |"); continue; }
    [[ " ${queue[*]} " == *" $t "* ]] || queue+=("$t")
  done
else
  for t in "$dir"/issues/[0-9][0-9]-*.md; do
    [[ -f $t && $(field "$t" Status) == ready-for-agent ]] && queue+=("$t")
  done
fi

for t in "${queue[@]}"; do
  work "$t"
done

(( ${#rows[@]} )) || rows=('| - | nothing to work | - | - | - | - |')
done_count=0 blocked_count=0 skipped_count=0
for r in "${rows[@]}"; do
  case $r in
    *'| done |'*) done_count=$((done_count + 1)) ;;
    *'| blocked |'*) blocked_count=$((blocked_count + 1)) ;;
    *'| skipped |'*) skipped_count=$((skipped_count + 1)) ;;
  esac
done
report=$dir/afk-report.md
[[ -f $report ]] || printf '# AFK runs of %s\n' "$effort" >"$report"
{
  printf '\n## %s\n\n' "$(date '+%F %H:%M')"
  echo '| Ticket | Outcome | Commit | Cost (USD) | Turns | Note |'
  echo '|---|---|---|---|---|---|'
  printf '%s\n' "${rows[@]}"
} >>"$report"
commit "docs: record an AFK run of $effort

The run ended with $done_count tickets done, $blocked_count blocked and $skipped_count skipped.

Refs: $dir/map.md" "$report"
echo "afk: $done_count done, $blocked_count blocked, $skipped_count skipped; report in $wt/$report on $branch"
