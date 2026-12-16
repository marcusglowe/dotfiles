fpath=(~/.zsh $fpath)

# Docker Desktop CLI completions (must be on fpath before compinit in completion.zsh)
fpath=($HOME/.docker/completions $fpath)

source ~/.zsh/cached_eval.zsh

autoload -Uz check_should_update
check_should_update;
should_update=$?

# Configuration
source ~/.zsh/exports.zsh
source ~/.zsh/bootstrap.zsh
source ~/.zsh/plugins.zsh
source ~/.zsh/completion.zsh
source ~/.zsh/prompt.zsh
source ~/.zsh/keybindings.zsh
source ~/.zsh/aliases.zsh

# Functions
source ~/.zsh/git.zsh
source ~/.zsh/pr.zsh
source ~/.zsh/dev.zsh
source ~/.zsh/fzf.zsh
source ~/.zsh/claude.zsh
source ~/.zsh/utils.zsh

# Tool integrations
_cached_eval ship ship ship init
_cached_eval prr prr prr init

# Machine-specific / private config (untracked). Sourced last so it can override.
[ -f ~/.zsh/local.zsh ] && source ~/.zsh/local.zsh

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
