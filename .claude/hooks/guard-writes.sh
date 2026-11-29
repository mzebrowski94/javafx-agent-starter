#!/usr/bin/env bash
# PreToolUse hook on Bash, Edit, Write and NotebookEdit: a write to a path
# behind an Edit(...) ask rule in .claude/settings.json asks the human. The
# rules are rooted at $CLAUDE_PROJECT_DIR; inside an agent worktree
# (.claude/worktrees/<name>/) they apply below that prefix too. A shell write
# asks anywhere; a file tool asks only inside a worktree, since the Edit rules
# already cover the main checkout. It never allows or denies. On no match, or
# on input it cannot read, it prints nothing and exits 0, so the normal
# permission rules decide. Knowingly leaky (variables, eval, bash -c, scripts):
# it targets accidental writes.
set -u
shopt -s extglob

bs='\' dq='"'
sq_re=$'^\'[^\']*\''
dq_re=$'^"([^"\\\\]|\\\\.)*"'
plain_re=$'^[^ \t\r\n\'"\\\\;&|<>()\x60]+'
blank_re=$'^[ \t\r]+'
op_re=$'^(&>>|&>|>>|>[|]|>&|<<-|<<<|<<|<&|<>|&&|[|][|]|[|]&|;;|[;&|<>()\x60])'

IFS= read -r -d '' input || true

# Sets value to the string of the first "<key>": "..." in the hook input,
# decoded except for \uXXXX escapes. Fails when there is none.
json_string() {
  local key_re="\"$1\"[[:space:]]*:[[:space:]]*\"" rest
  [[ $input =~ $key_re ]] || return 1
  rest=${input#*"${BASH_REMATCH[0]}"}
  rest=${rest//'\\'/$'\x01'}
  rest=${rest//'\"'/$'\x02'}
  [[ $rest == *'"'* ]] || return 1
  value=${rest%%'"'*}
  value=${value//'\n'/$'\n'}
  value=${value//'\t'/$'\t'}
  value=${value//'\r'/$'\r'}
  value=${value//'\/'/'/'}
  value=${value//'\b'/}
  value=${value//'\f'/}
  value=${value//$'\x02'/"$dq"}
  value=${value//$'\x01'/"$bs"}
}

# Sets abs to path $1 with forward slashes, C:/... for drive paths (/c/... too)
# and no trailing slash.
absolute() {
  abs=${1//"$bs"/'/'}
  if [[ $abs =~ ^/([a-zA-Z])(/.*)?$ ]]; then
    abs="${BASH_REMATCH[1]}:${BASH_REMATCH[2]:-/}"
  fi
  [[ $abs == ?*/ ]] && abs=${abs%%+(/)}
  [[ $abs == [a-zA-Z]: ]] && abs+=/
}

# Sets rel to path $1 relative to the project root and normalized, seen from
# directory $2 (relative to the root; "?" when unknown). Fails for a path
# outside the root.
resolve() {
  local p part out=()
  absolute "$1"
  p=$abs
  case $p in
    '~'*) return 1 ;;
    /* | [a-zA-Z]:/*)
      shopt -s nocasematch
      if [[ $p == "$root" ]]; then
        p=''
      elif [[ $p == "$root"/* ]]; then
        p=${p:${#root}+1}
      else
        shopt -u nocasematch
        return 1
      fi
      shopt -u nocasematch
      ;;
    *)
      [[ $2 == '?' ]] && return 1
      p=$2/$p
      ;;
  esac
  while [[ -n $p ]]; do
    part=${p%%/*}
    if [[ $p == */* ]]; then p=${p#*/}; else p=''; fi
    case $part in
      '' | .) ;;
      ..)
        (( ${#out[@]} )) || return 1
        unset 'out[-1]'
        ;;
      *) out+=("$part") ;;
    esac
  done
  local IFS=/
  rel="${out[*]}"
}

# Sets hit to the ask rule guarding repo-relative path $1, and worktree to the
# agent worktree the path lies in ('' for the main checkout). A path holding
# glob characters counts when the rule's file or directory matches it.
guarded() {
  local p=$1 rule base found=1
  shopt -s nocasematch
  worktree=''
  if [[ $p =~ $worktree_re ]]; then
    worktree=${BASH_REMATCH[1]} p=${BASH_REMATCH[2]}
  fi
  for rule in "${rules[@]}"; do
    base=${rule%/\*\*}
    if [[ $p == "$rule" || $p == "$base" || ($base != "$rule" && $p == "$base"/*) ]] ||
      [[ $p == *[*?[]* && $base == $p ]]; then
      hit=$rule found=0
      break
    fi
  done
  shopt -u nocasematch
  return $found
}

# Asks when path $1, as written in the tool input, is guarded (for a file tool,
# only inside a worktree). Options are no paths.
check() {
  [[ -n $1 && $1 != -* ]] && resolve "$1" "$cwd" && [[ -n $rel ]] && guarded "$rel" || return 0
  [[ $tool == Bash || -n $worktree ]] || return 0
  rel=${rel//[[:cntrl:]]/}
  rel=${rel//"$bs"/"$bs$bs"}
  rel=${rel//"$dq"/"$bs$dq"}
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"This %s writes to %s, which the ask rule Edit(/%s) in .claude/settings.json guards%s."}}\n' \
    "$subject" "$rel" "$hit" "${worktree:+ in agent worktrees too}"
  exit 0
}

# Splits command $1 into tok[] and typ[] ("w" word, "o" operator), with
# quotes removed, comments and here-document bodies dropped. Fails on an
# unterminated quote.
lex() {
  local s=$1 word='' have=0 m d after_heredoc='' t
  local -a pending=()
  tok=() typ=()
  while [[ -n $s ]]; do
    if [[ $s =~ $plain_re ]]; then
      m=${BASH_REMATCH[0]}
      if (( !have )) && [[ $m == '#'* ]]; then
        if [[ $s == *$'\n'* ]]; then s=$'\n'${s#*$'\n'}; else s=''; fi
        continue
      fi
      word+=$m have=1 s=${s:${#m}}
    elif [[ $s == "'"* ]]; then
      [[ $s =~ $sq_re ]] || return 1
      m=${BASH_REMATCH[0]}
      s=${s:${#m}} m=${m:1:${#m}-2}
      word+=$m have=1
    elif [[ $s == '"'* ]]; then
      [[ $s =~ $dq_re ]] || return 1
      m=${BASH_REMATCH[0]}
      s=${s:${#m}} m=${m:1:${#m}-2}
      m=${m//"$bs$bs"/$'\x01'}
      m=${m//"$bs$dq"/"$dq"}
      m=${m//"$bs\$"/'$'}
      m=${m//"$bs"$'\x60'/$'\x60'}
      m=${m//"$bs"$'\n'/}
      m=${m//$'\x01'/"$bs"}
      word+=$m have=1
    elif [[ $s == "$bs"* ]]; then
      [[ ${s:1:1} == $'\n' ]] || word+=${s:1:1} have=1
      s=${s:2}
    elif [[ $s =~ $blank_re ]]; then
      flush_word
      s=${s:${#BASH_REMATCH[0]}}
    elif [[ $s == $'\n'* ]]; then
      flush_word
      tok+=($'\n') typ+=(o)
      s=${s:1}
      skip_heredoc_bodies
    elif [[ $s =~ $op_re ]]; then
      m=${BASH_REMATCH[0]}
      # A file descriptor number belongs to its redirection: 2>file.
      if (( have )) && [[ $word == +([0-9]) && $m == [\<\>]* ]]; then
        word='' have=0
      fi
      flush_word
      tok+=("$m") typ+=(o)
      s=${s:${#m}}
      case $m in
        '<<-') after_heredoc=- ;;
        '<<') after_heredoc=+ ;;
      esac
    else
      return 1
    fi
  done
  flush_word
}

# Helpers of lex, working on its locals.
flush_word() {
  (( have )) || return 0
  if [[ -n $after_heredoc ]]; then
    pending+=("$after_heredoc$word")
    after_heredoc=''
  fi
  tok+=("$word") typ+=(w)
  word='' have=0
}

skip_heredoc_bodies() {
  for d in "${pending[@]}"; do
    t=$'\n'$s
    if [[ $d == -* ]]; then
      d=${d:1}
      if [[ $t == *$'\n'*($'\t')"$d"$'\n'* ]]; then
        s=${t#*$'\n'*($'\t')"$d"$'\n'}
      else
        s=''
      fi
    else
      d=${d:1}
      if [[ $t == *$'\n'"$d"$'\n'* ]]; then
        s=${t#*$'\n'"$d"$'\n'}
      else
        s=''
      fi
    fi
  done
  pending=()
}

# Asks when the simple command in seg[] writes to a guarded path; follows cd.
check_segment() {
  local i=0 n=${#seg[@]} cmd w all=0
  local -a args=()
  while (( i < n )); do
    w=${seg[i]}
    if [[ $w =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then
      (( i++ ))
      continue
    fi
    case $w in
      sudo | env | command | builtin | exec | nice | nohup | time | xargs)
        (( i++ ))
        while (( i < n )) && [[ ${seg[i]} == -* ]]; do (( i++ )); done
        continue
        ;;
    esac
    break
  done
  (( i < n )) || return 0
  cmd=${seg[i]##*/}
  args=("${seg[@]:i+1}")
  case $cmd in
    cd)
      if (( ${#args[@]} )) && [[ ${args[0]} != - ]] && resolve "${args[0]}" "$cwd"; then
        cwd=$rel
      else
        cwd='?'
      fi
      return 0
      ;;
    tee | rm | rmdir | unlink | shred | touch | truncate | mkdir | chmod | chown | mv) all=1 ;;
    cp | ln | install)
      for w in "${args[@]}"; do
        [[ $w == -t* || $w == --target-directory* ]] && all=1
      done
      if (( !all && ${#args[@]} )); then
        check "${args[-1]}"
      fi
      ;;
    dd)
      for w in "${args[@]}"; do
        [[ $w == of=* ]] && check "${w#of=}"
      done
      ;;
    sed | perl)
      # In place only with -i; the script (after -e, else the first operand) is no path.
      local script=1 skip=0 j
      for w in "${args[@]}"; do
        [[ $w == -+([a-zA-Z])i* || $w == -i* || $w == --in-place* ]] && all=1
        [[ $w == -*([a-zA-Z])[eEf] || $w == --expression* || $w == --file* ]] && script=0
      done
      (( all )) || return 0
      for j in "${!args[@]}"; do
        w=${args[j]}
        if (( skip )); then
          skip=0
        elif [[ $w == -*([a-zA-Z])[eEf] || $w == --expression || $w == --file ]]; then
          skip=1
        elif [[ $w != -* ]] && (( script )); then
          script=0
        else
          check "$w"
        fi
      done
      return 0
      ;;
    git)
      i=0
      while (( i < ${#args[@]} )); do
        case ${args[i]} in
          -C | -c) (( i += 2 )) ;;
          -*) (( i++ )) ;;
          *) break ;;
        esac
      done
      case ${args[i]:-} in
        checkout | restore | rm | mv) all=1 ;;
      esac
      ;;
  esac
  if (( all )); then
    for w in "${args[@]}"; do check "$w"; done
  fi
  return 0
}

tool=Bash field=command subject=command
json_string tool_name && tool=$value
case $tool in
  Edit | Write) field=file_path subject=$tool ;;
  NotebookEdit) field=notebook_path subject=$tool ;;
  *) tool=Bash ;;
esac
json_string "$field" || exit 0
command=$value
cwd_in=''
json_string cwd && cwd_in=$value

absolute "${CLAUDE_PROJECT_DIR:-$PWD}"
root=$abs
settings=''
IFS= read -r -d '' settings <"${CLAUDE_PROJECT_DIR:-.}/.claude/settings.json" 2>/dev/null
ask_re='"ask"[[:space:]]*:[[:space:]]*\[([^]]*)\]'
[[ $settings =~ $ask_re ]] || exit 0
list=${BASH_REMATCH[1]}
rule_re='"Edit\(/([^/"][^"]*)\)"'
rules=()
while [[ $list =~ $rule_re ]]; do
  rules+=("${BASH_REMATCH[1]}")
  list=${list#*"${BASH_REMATCH[0]}"}
done
(( ${#rules[@]} )) || exit 0
worktree_re='^\.claude/worktrees/([^/]+)/(.+)$'

cwd=''
if [[ -n $cwd_in ]]; then
  resolve "$cwd_in" '' && cwd=$rel || cwd='?'
fi

if [[ $tool != Bash ]]; then
  check "$command"
  exit 0
fi

# Most commands name no guarded path at all: they skip the lexer.
if [[ -z $cwd || $cwd =~ ^\.claude/worktrees/[^/]+$ ]]; then
  lower=${command,,}
  named=0
  for rule in "${rules[@]}"; do
    first=${rule%%/*}
    [[ $lower == *"${first,,}"* ]] && named=1
  done
  [[ $lower == *[*?[]* ]] && named=1
  (( named )) || exit 0
fi

lex "$command" || exit 0

seg=()
redirect=''
for i in "${!tok[@]}"; do
  w=${tok[i]}
  if [[ ${typ[i]} == w ]]; then
    case $redirect in
      write) check "$w" ;;
      dup) [[ $w == +([0-9])?(-) || $w == - ]] || check "$w" ;;
      skip) ;;
      *) seg+=("$w") ;;
    esac
    redirect=''
    continue
  fi
  case $w in
    '>' | '>>' | '>|' | '&>' | '&>>' | '<>') redirect=write ;;
    '>&') redirect=dup ;;
    '<' | '<&' | '<<' | '<<-' | '<<<') redirect=skip ;;
    *)
      check_segment
      seg=() redirect=''
      ;;
  esac
done
check_segment
exit 0
