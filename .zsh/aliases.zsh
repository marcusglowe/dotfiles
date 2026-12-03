# Navigation
alias eng="cd $eng"
alias cli="cd $cli"
alias worktrees="cd $worktrees"

alias .="cd ./"
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias .....="cd ../../../.."
alias ......="cd ../../../../.."
alias .......="cd ../../../../../.."
alias ........="cd ../../../../../../.."

alias root='cd $(git rev-parse --show-toplevel)'

# Git
alias log='git log --graph'
alias list='git branch -a'
alias branch='git branch -a'
alias commit='git commit'
alias pull='git pull'
alias checkout='git checkout'
alias push='git push'
alias changes='git d HEAD'
alias main='root && git checkout main'
alias copychanges='root && git diff | pbcopy'
alias copystaged='root && git diff --staged | pbcopy'
alias openpr='open "$(git remote get-url origin | sed "s/\.git$//" | sed "s|git@github.com:|https://github.com/|")/pull/$(git branch --show-current)"'

# Claude
alias c='claude --permission-mode bypassPermissions'

# Tools
alias vim="$(which nvim)"
alias cat=ccat
alias ctags='es-ctags'
alias watch='yarn watch --verbose false'
alias tree="find . -print | sed -e 's;[^/]*/;|____;g;s;____|; |;g'"
alias tree2="find . -depth 2 -print | sed -e 's;[^/]*/;|_;g;s;_|; |;g'"
alias tc='yarn typecheck'
alias lint='root && yarn lint'

# Misc
alias tls='tmux capture-pane -pS -50000 | fzf --tac --no-sort --exact'

# Tmux clear override
if [[ $TMUX ]]; then
  alias clear='clear && tmux clear-history'
fi
