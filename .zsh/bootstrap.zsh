# One-time directory setup (always runs)
if ! [ -d $eng ]; then
  echo "~/eng directory not there, creating";
  mkdir $eng;
fi

# Periodic install checks — skip if not update time
[[ $should_update -ne 1 ]] && return

# Core tools
if ! command -v xcodebuild > /dev/null; then
  echo "xcode command line tools not installed. Installing...";
  xcode-select --install;
fi

if ! command -v brew > /dev/null; then
  echo "brew not installed. Installing...";
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)";
  if [ -f /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)";
  elif [ -f /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)";
  fi
fi

if ! find $HOME/Library/Fonts/*Nerd* > /dev/null; then
  echo "Nerd fonts not found, installing";
  brew tap homebrew/cask-fonts;
  brew install font-fira-code-nerd-font;
fi

if ! [ -f "$OH_MY_ZSH" ]; then
  echo "Oh My ZSH not installed. Installing...";
  # RUNZSH/CHSH=no: don't exec a nested zsh mid-bootstrap or change the login shell
  RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --keep-zshrc
fi

# CLI tools (brew)
if ! command -v gh > /dev/null; then
  echo "github cli not installed. Installing...";
  brew install gh;
fi

if ! command -v cargo > /dev/null; then
  echo "rust not installed. Installing...";
  brew install rust;
fi

if ! command -v terraform > /dev/null; then
  echo "terraform cli not installed. Installing...";
  brew tap hashicorp/tap;
  brew install hashicorp/tap/terraform;
fi

if ! command -v zoxide > /dev/null; then
  echo "zoxide not installed. Installing...";
  brew install zoxide;
  eval "$(zoxide init zsh)"
fi

if ! command -v bat > /dev/null; then
  echo "bat not installed. Installing...";
  brew install bat;
fi

if ! command -v glow > /dev/null; then
  echo "glow not installed. Installing...";
  brew install glow;
fi

if ! command -v nvim > /dev/null; then
  echo "nvim not installed. Installing...";
  brew install neovim;
fi

if ! command -v pg_format > /dev/null; then
  echo "pgformatter not installed. Installing...";
  brew install pgformatter;
fi

if ! command -v ccat > /dev/null; then
  echo "ccat not installed. Installing...";
  brew install ccat;
fi

if ! command -v yq > /dev/null; then
  echo "yq not installed. Installing...";
  brew install yq;
fi

if ! command -v fd > /dev/null; then
  echo "fd not installed. Installing...";
  brew install fd;
fi

if ! command -v ag > /dev/null; then
  echo "ag not installed. Installing...";
  brew install the_silver_searcher;
fi

if ! command -v rg > /dev/null; then
  echo "rg not installed. Installing...";
  brew install ripgrep;
fi

if ! command -v fzf > /dev/null; then
  echo "fzf not installed. Installing...";
  brew install fzf;
  $(brew --prefix)/opt/fzf/install;
fi

if ! command -v agent-browser > /dev/null; then
  echo "agent-browser not installed. Installing...";
  brew install agent-browser;
  agent-browser install;
fi

# CLI tools (npm) — make sure npm exists before the global installs below
if ! command -v npm > /dev/null; then
  echo "npm not installed. Installing...";
  nvm install stable;
fi

if ! command -v oxlint > /dev/null; then
  echo "oxlint not installed. Installing...";
  npm install -g oxlint;
fi

if ! command -v oxfmt > /dev/null; then
  echo "oxfmt not installed. Installing...";
  npm install -g oxfmt;
fi

if ! command -v bash-language-server > /dev/null; then
  echo "bash-language-server not installed. Installing...";
  npm install -g bash-language-server;
fi

if ! command -v yarn > /dev/null; then
  echo "yarn not installed. Installing...";
  npm install --global yarn;
fi

if ! command -v git-split-diffs > /dev/null; then
  echo "git-split-diffs not installed. Installing...";
  npm install --global git-split-diffs;
fi

# Vim
if ! [ -f "${XDG_DATA_HOME:-$HOME/.local/share}"/nvim/site/autoload/plug.vim ]; then
  echo "vim-plug not installed. Installing...";
  sh -c 'curl -fLo "${XDG_DATA_HOME:-$HOME/.local/share}"/nvim/site/autoload/plug.vim --create-dirs \
    https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim'
  echo "Installing plugins...";
  nvim +PlugInstall +qall;
fi

# Python
if ! command -v pyenv > /dev/null; then
  echo "pyenv not installed. Installing...";
  brew install openssl readline sqlite3 xz zlib;
  brew install pyenv;
  source ~/.zprofile;
fi

if ! command -v pip3 > /dev/null; then
  echo "checking for latest pip...";
  python3 -m ensurepip --upgrade > /dev/null;
fi

brew list pyenv-virtualenv > /dev/null || brew install pyenv-virtualenv;

# NVM
if ! [ -d ~/.nvm ]; then
  echo "nvm not installed. Installing...";
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.1/install.sh | bash
fi

# Antigen
if ! [ -f ~/antigen.zsh ]; then
  echo "antigen not installed. Installing...";
  curl -fsSL https://raw.githubusercontent.com/zsh-users/antigen/master/bin/antigen.zsh > ~/antigen.zsh;
  source ~/antigen.zsh;
fi

# Terraform
if ! command -v terraform-ls > /dev/null; then
  echo "Terraform LS not installed. Installing...";
  brew install hashicorp/tap/terraform-ls
fi

if ! command -v tflint > /dev/null; then
  echo "tflint not installed. Installing...";
  brew install tflint
fi

# GPG
brew list gnupg > /dev/null || brew install gnupg;
brew list pinentry-mac > /dev/null || brew install pinentry-mac;

# Personal CLI — personal machines only (set DOTFILES_PROFILE=work in ~/.zshenv to skip).
# Runs last so yarn is already installed; only builds if the clone succeeds.
if [[ "${DOTFILES_PROFILE:-personal}" == personal ]] && ! [ -d $eng/cli ]; then
  echo "personal cli not installed. Installing...";
  if git clone git@github.com:marcusglowe/personal-cli.git $eng/cli; then
    (cd $eng/cli && yarn && yarn local);
  else
    echo "personal cli clone failed (GitHub SSH access?); will retry on next update check";
  fi
fi
