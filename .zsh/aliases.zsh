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
if command -v isaac &>/dev/null; then
  alias c='isaac --claude --permission-mode bypassPermissions'
else
  alias c='claude --permission-mode bypassPermissions'
fi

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

# Ripple: bring up its arclet and open the OpenCode client on it (new session; `ripple -c` continues).
ripple() { CLIENT=1 ~/src/ripple/bin/up ripple-oc "$@"; }
alias ripple-web='~/src/ripple/bin/up ripple-oc'

# Experimental repo (databricks-eng/experimental-marcus-lowe) and the Who menu-bar app in it.
alias exp='cd ~/src/experimental-marcus-lowe'
# editwho: jump into Who's source, pull latest, and start Claude there (args pass through, e.g. `editwho -c`).
editwho() {
  cd ~/src/experimental-marcus-lowe/who || return
  git -C .. pull -q --ff-only || echo "editwho: couldn't fast-forward; continuing on local state" >&2
  c "$@"
}
