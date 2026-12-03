# Vim mode
bindkey -v

# Show mode indicator in prompt
function zle-line-init zle-keymap-select {
errorText="%(?.%F.%F{red}❌ [%?])%f"
mode="${${KEYMAP/vicmd/normal}/(main|viins)/insert}"
if [[ $mode != "insert" ]]
then
  RPS1="$errorText %F{8}${_sysinfo}%f %F{green} NORMAL%f %t"
else
  RPS1="$errorText %F{8}${_sysinfo}%f %F{yellow} INSERT%f %t"
fi
RPS2=$RPS1
zle reset-prompt
}

zle -N zle-line-init
zle -N zle-keymap-select

# Autosuggest
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_USE_ASYNC=true

# History search with up/down arrows
bindkey "\e[A" history-search-backward
bindkey "\e[B" history-search-forward

# Remove vim window movement keybindings
bindkey -r viins "^W"
bindkey -r viins "^H"
bindkey -r viins "^J"
bindkey -r viins "^K"
bindkey -r viins "^L"

# ctrl + arrow keys for word movement
bindkey -e
bindkey '\e\e[C' forward-word
bindkey '\e\e[D' backward-word
