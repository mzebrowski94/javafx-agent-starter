#!/usr/bin/env bash
# The agent's verify round: format, run the full build, print only what to fix.
# Green prints "VERIFY: PASS" and stamps the tree; red prints the filtered
# errors and the log path, and exits 1. The whole log is in target/verify.log.
set -u

here=${BASH_SOURCE[0]%/*}
[[ $here == "${BASH_SOURCE[0]}" ]] && here=.
source "$here/lib/tree-stamp.sh"

cd "$(git rev-parse --show-toplevel)" || exit 1
root=$(pwd -W 2>/dev/null || pwd)
log=target/verify.log
stamp=target/verify.stamp

mkdir -p target
rm -f "$stamp"

# Absolute paths (/D:/…/, D:\…\, /home/…/) become repo-relative, and the
# backslashes of Windows paths become slashes.
normalize() {
  local slash=${root//\\//} back=${root//\//\\}
  sed -E \
    -e 's/\r$//' \
    -e "s#/?${slash//./\\.}/##g" \
    -e "s#${back//\\/\\\\}\\\\##g" \
    -e ':a' -e 's#([[:alnum:]_.$-])\\([[:alnum:]_.$-])#\1/\2#' -e 'ta'
}

# Keeps [ERROR] lines, [WARNING] <file>:[line,col] lines (javac lint text) and
# their unprefixed continuation lines; drops everything else.
filter() {
  local line body keep=0 in_failure=0
  local -A seen=()
  while IFS= read -r line; do
    case $line in
      '[ERROR]'*)
        keep=0
        body=${line#'[ERROR]'}
        body=${body# }
        body=${body% -> \[Help [0-9]*\]}
        body=${body%"${body##*[![:space:]]}"}
        case $body in
          # Maven boilerplate, the reactor summary, Spotless's suppression hint.
          '' | 'BUILD FAILURE' | 'COMPILATION ERROR :' | '-> [Help'* | '[Help '[0-9]*'] http'* | \
            'To see the full stack trace'* | 'Re-run Maven using'* | \
            'For more information about the errors'* | 'After correcting the problems'* | \
            *' -rf :'* | 'See dump files'* | *'Resolve these lints or suppress'* | \
            *' FAILURE ['*'s]')
            continue ;;
          # Surefire's per-test block; the summary after the run repeats it.
          *'<<< FAILURE!'* | *'<<< ERROR!'*)
            continue ;;
          'Failed to execute goal '*)
            in_failure=1
            if [[ $body =~ ^Failed\ to\ execute\ goal\ [^:]+:([^:]+):[^:]+:([^ ]+)\ \([^\)]*\)\ on\ project\ ([^:]+):\ ?(.*)$ ]]; then
              body="${BASH_REMATCH[1]}:${BASH_REMATCH[2]} failed on ${BASH_REMATCH[3]}: ${BASH_REMATCH[4]%%: Compilation failure*}"
              body=${body%: }
            fi
            ;;
        esac
        # maven-checkstyle-plugin's module-relative summary of the audit lines above it.
        if [[ $body =~ ^[^/\ ][^\ ]*:\[[0-9]+,[0-9]+\]\ \([a-z]+\)\ [A-Za-z#]+:\  ]]; then
          continue
        fi
        # The "Failed to execute goal" block repeats the compiler errors.
        if (( in_failure )) && [[ -n ${seen[$body]+x} ]]; then
          continue
        fi
        ;;
      '[WARNING]'*)
        keep=0
        body=${line#'[WARNING] '}
        [[ $body =~ ^[^\ ]+:\[[0-9]+,[0-9]+\] ]] || continue
        ;;
      '['[A-Z]*']'*)
        keep=0
        continue
        ;;
      *)
        (( keep )) || continue
        body=$line
        # Blank lines, stack frames, Checkstyle's "Audit done.".
        if [[ $body =~ ^[[:space:]]*$ || $body =~ ^[[:space:]]+at\  ||
          $body =~ ^[[:space:]]*\.\.\.\ [0-9]+\ more || $body == 'Audit done.' ]]; then
          continue
        fi
        ;;
    esac
    seen[$body]=1
    keep=1
    printf '%s\n' "$body"
  done
}

fail() {
  local errors last
  errors=$(normalize <"$log" | filter)
  if [[ -n $errors ]]; then
    printf '%s\n' "$errors"
  else
    mapfile -t last <"$log"
    printf '%s\n' "${last[@]: -30}"
  fi
  printf 'VERIFY: FAIL (full log: %s)\n' "$log"
  exit 1
}

./mvnw -B -ntp spotless:apply >"$log" 2>&1 || fail
./mvnw -B -ntp verify >>"$log" 2>&1 || fail

tree_stamp >"$stamp" || rm -f "$stamp"
echo 'VERIFY: PASS'
