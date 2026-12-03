cc() {
  local project_key="${PWD//\//-}"
  local flags=(--permission-mode=bypassPermissions)
  [[ -d ~/.claude/projects/${project_key} ]] && ls ~/.claude/projects/${project_key}/*.jsonl &>/dev/null && flags+=(--continue)
  claude "${flags[@]}" "$@"
}

fix_conflicts() {
  local flags=(-p --permission-mode=bypassPermissions)
  [[ "$1" == "-i" ]] && flags=(--permission-mode=bypassPermissions)
  claude "${flags[@]}" "Fix all git merge conflicts in this repository. For each conflicted file, examine the conflict markers and resolve them intelligently based on the intent of both sides. After resolving, stage the files with git add, commit and push"
}

fix_pr() {
  local flags=(-p --permission-mode=bypassPermissions)
  [[ "$1" == "-i" ]] && flags=(--permission-mode=bypassPermissions)
  claude "${flags[@]}" "Use the gh CLI to find review comments on the current PR. Address all the review comments by making the requested changes to the code. After resolving, stage the files with git add, commit and push"
}

fix_tests() {
  local flags=(-p --permission-mode=bypassPermissions)
  [[ "$1" == "-i" ]] && flags=(--permission-mode=bypassPermissions)
  claude "${flags[@]}" "Use the gh CLI to find any actions that ran on this PR, inspect the outputs and update any tests that are out of date as a result of the changes. To run the tests, run the appropriate test command for the affected area. After fixing, stage the files with git add, commit and push."
}

fix_checks() {
  local flags=(-p --permission-mode=bypassPermissions)
  [[ "$1" == "-i" ]] && flags=(--permission-mode=bypassPermissions)
  claude "${flags[@]}" "Use the gh CLI to find any checks that are currently failing that need to be fixed. Examine the output and fix them. If you need to run tests, run the appropriate test command for the affected area. After fixing, stage the files with git add, commit and push."
}
