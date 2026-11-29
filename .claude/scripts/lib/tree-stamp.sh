# Shared by verify.sh and the Stop hook: one definition of "the tree".
# The tree is the content of the working tree, every untracked, non-ignored
# file included and .scratch/ (wayfinder tickets) left out, whether committed
# or not. Its stamp is the git tree id of that content, so committing or
# amending verified work keeps the stamp. Call it from the repository root.

tree_stamp() {
  local index tmp status
  index=$(git rev-parse --git-path index) || return 1
  tmp=$PWD/target/tree-stamp.$$.index
  mkdir -p target
  # A copy of the real index keeps its stat cache, so unchanged files are not rehashed.
  if [[ -f $index ]]; then
    cp "$index" "$tmp" || return 1
  fi
  (
    export GIT_INDEX_FILE=$tmp
    git add -A -- . ':(exclude).scratch' &&
      git rm -r -q --cached --ignore-unmatch -- .scratch &&
      git write-tree
  )
  status=$?
  rm -f "$tmp"
  return $status
}
