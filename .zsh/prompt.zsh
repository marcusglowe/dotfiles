# Version control info
autoload -Uz vcs_info
precmd() { vcs_info; _sysinfo="$(cat ~/.sysinfo 2>/dev/null)" }

zstyle ':vcs_info:git:*' formats '%b'

setopt PROMPT_SUBST
_getClient() {
  location=$(pwd);
  branch="${vcs_info_msg_0_}";
  if [[ $location = $worktrees/* ]] then
    repoPath=$(_github_repo_path);
    wtRoot=$(git rev-parse --show-toplevel 2>/dev/null);
    if [[ -n "$wtRoot" ]] then
      relativePathFromRepo="${location/$wtRoot/"."}"
      echo "%F{yellow}[${repoPath}]%f $relativePathFromRepo %F{green}(${branch})%f";
    else
      pathFromWorktrees="${location/$worktrees\//""}";
      echo "%F{yellow}[${repoPath}]%f \$worktrees/$pathFromWorktrees %F{green}(${branch})%f";
    fi
  else
    echo "%~ %F{green}(${branch})%f";
  fi
}
PROMPT='$(_getClient) '
