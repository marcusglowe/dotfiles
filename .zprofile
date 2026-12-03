# Static equivalent of `brew shellenv` (it forks brew's bash wrapper on every login).
export HOMEBREW_PREFIX="/opt/homebrew"
export HOMEBREW_CELLAR="/opt/homebrew/Cellar"
export HOMEBREW_REPOSITORY="/opt/homebrew"
fpath[1,0]="/opt/homebrew/share/zsh/site-functions"
export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}"
export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"

# Equivalent of `pyenv init --path` without the bash subprocess.
path=("$HOME/.pyenv/shims" ${path:#$HOME/.pyenv/shims})
