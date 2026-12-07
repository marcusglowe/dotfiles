# Git completion (bash)
if [ -f /usr/local/etc/bash_completion.d/git-completion.bash ]; then
  source /usr/local/etc/bash_completion.d/git-completion.bash
elif [ -f /opt/homebrew/etc/bash_completion.d/git-completion.bash ]; then
  source /opt/homebrew/etc/bash_completion.d/git-completion.bash
fi

# ZSH completion
autoload -U compinit && compinit
autoload -U bashcompinit && bashcompinit

complete -F _upto upto

# Git completion style
zstyle ':completion:*:*:git:*' script ~/.git-completion.bash

# Auto complete custom functions with git
if [ -f ~/.git-completion.bash ]; then
  compdef _git_pull pull;
  compdef _git_diff changes;
fi
