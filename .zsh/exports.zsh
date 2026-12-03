# Shell framework
export ZSH="$HOME/.oh-my-zsh"
export OH_MY_ZSH=$ZSH/oh-my-zsh.sh
export HUSKY=0
export GIT_MERGE_AUTOEDIT=no

# NVM: put the default node on PATH directly; nvm.sh (slow) only loads the first time `nvm` is run.
export NVM_DIR="$HOME/.nvm"
() {
  local want=${$(<$NVM_DIR/alias/default 2>/dev/null)#v}
  local -a dirs=($NVM_DIR/versions/node/v${want}(|.*)(N/nOn))
  (( $#dirs )) || dirs=($NVM_DIR/versions/node/v*(N/nOn))
  (( $#dirs )) || return
  export NVM_BIN=$dirs[1]/bin NVM_INC=$dirs[1]/include/node
  path=($NVM_BIN $path)
}
nvm() {
  unfunction nvm
  source "$NVM_DIR/nvm.sh" --no-use
  nvm "$@"
}

# Project directories
export eng=$HOME/eng
export cli=$eng/cli
export worktrees=$eng/worktrees

# PATH
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/bin:$PATH"
export PATH="$HOME/.pyenv/bin:$PATH"
export PATH="$HOME/go/bin:$PATH"
export PATH="$HOME/.yarn/bin:$HOME/.config/yarn/global/node_modules/.bin:$PATH"
export PATH="$HOME/cli/.bin:$PATH"
export ANDROID_SDK_ROOT=/Users/marcus/Library/Android/sdk
export PATH=$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$PATH

# Bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Python: static equivalent of `pyenv init -` (skips its bash subprocess and `pyenv rehash`)
export PYENV_SHELL=zsh
path=("$HOME/.pyenv/shims" ${path:#$HOME/.pyenv/shims})
[[ -n ${commands[pyenv]} ]] && source "${commands[pyenv]:A:h:h}/completions/pyenv.zsh"
pyenv() {
  local command=${1:-}
  [ "$#" -gt 0 ] && shift
  case "$command" in
  activate|deactivate|rehash|shell)
    eval "$(pyenv "sh-$command" "$@")"
    ;;
  *)
    command pyenv "$command" "$@"
    ;;
  esac
}
_cached_eval pyenv-virtualenv pyenv pyenv virtualenv-init -
export PYENV_VIRTUALENV_DISABLE_PROMPT=1

# Editor
export VISUAL="${commands[nvim]}"
export EDITOR="$VISUAL"
export MANPAGER='nvim +Man!'
export MANWIDTH=999

# Terminal / colors
export TERM=xterm-256color
export GREP_OPTIONS='--color=auto'
export CLICOLOR=1
export LSCOLORS=Exfxcxdxbxegedabagacad
export GPG_TTY=$TTY

# History
HISTFILESIZE=10000000
HISTSIZE=1000000

# Shell options
setopt AUTO_CD
setopt EXTENDED_HISTORY

# FZF
export FZF_DEFAULT_COMMAND='rg --files --hidden'

# Dev
export NODE_ENV=development
export YARNHOOK_BYPASS=true

# Secrets (API keys, tokens — not committed to git)
[ -f ~/.zsh/secrets.zsh ] && source ~/.zsh/secrets.zsh
