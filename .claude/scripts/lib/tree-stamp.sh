# Shared by verify.sh and the Stop hook: one definition of "the tree".
# The tree is the diff against HEAD plus every untracked, non-ignored file,
# with .scratch/ (wayfinder tickets) left out of both.

tree_pathspec=(-- . ':(exclude).scratch')

tree_changed() {
  ! git diff HEAD --quiet "${tree_pathspec[@]}" ||
    [[ -n $(git ls-files --others --exclude-standard "${tree_pathspec[@]}") ]]
}

tree_stamp() {
  local untracked
  untracked=$(git ls-files --others --exclude-standard "${tree_pathspec[@]}")
  {
    git diff HEAD --binary --no-color --no-ext-diff --no-textconv "${tree_pathspec[@]}"
    printf '%s\n' "$untracked"
    if [[ -n $untracked ]]; then
      printf '%s\n' "$untracked" | git hash-object --stdin-paths
    fi
  } | git hash-object --stdin
}
