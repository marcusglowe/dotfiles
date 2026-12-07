# Antigen (installed by bootstrap.zsh; skip quietly until it exists)
if [ -f ~/antigen.zsh ]; then
source ~/antigen.zsh
antigen use oh-my-zsh

antigen bundle git
antigen bundle docker
antigen bundle docker-compose
antigen bundle yarn
antigen bundle zsh-users/zsh-completions
antigen bundle zsh-users/zsh-autosuggestions
antigen bundle softmoth/zsh-vim-mode@main

antigen apply
fi

# Oh My ZSH
[ -f "$OH_MY_ZSH" ] && source $OH_MY_ZSH;

# Antigen updates (periodic)
if [[ $should_update -eq 1 ]]; then
  echo "updating antigen...";
  antigen self-update;
  echo "updating antigen plugins...";
  antigen snapshot ~/.antigen/snapshot;
  antigen update;
fi

plugins=(dotenv)

# Tool completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
