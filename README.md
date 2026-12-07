# dotfiles

Personal macOS + zsh + neovim config, checked out directly into `$HOME`.

## Required software

1. iTerm2
1. Docker
1. Xcode

## Setup Steps

1. Update key repeat speed (https://support.apple.com/en-ie/guide/mac-help/mchl0311bdb4/mac)
1. Setup github SSH keys (https://docs.github.com/en/authentication/connecting-to-github-with-ssh/adding-a-new-ssh-key-to-your-github-account)
1. Clone this repo into your home directory (requires some additional steps since config is in place on top of existing files)
   1. `git init`
   1. `git remote add origin git@github.com:marcusglowe/dotfiles.git`
   1. `git pull origin main`
1. Open a new tab in terminal, which should install all required software
1. Update the iTerm profile:
   1. Go to iTerm2 > Preferences... > Profile > Import JSON Profile
   1. Choose the file in ~/.config/iTermProfile.json
1. Setup GPG keys for github (https://docs.github.com/en/authentication/managing-commit-signature-verification/generating-a-new-gpg-key)
   1. Alternatively, you can copy the key from another computer and use the same key with `gpg --list-keys`. `gpg --export-secret-key <PRIVATE_KEY_ID> > private.key`. `gpg --import private.key`
   1. Use the passpharse stored in dashlane
   1. The first time you commit, it will ask to use the passphrase this key was setup with, which is stored in Dashlane. After the first commit, it should be stored in keychain

## Private, untracked files

These are sourced if present and are never committed:

- `~/.zsh/secrets.zsh`: API keys and tokens (sourced from `exports.zsh`)
- `~/.zsh/local.zsh`: machine- or work-specific aliases, functions and env (sourced last from `.zshrc`). Optional hooks the shared config uses if defined: `cpenv <worktree>` (copy env files into a new worktree) and `_preview_urls <repo> <pr>` (PR preview URLs for `status`/`preview`)
- `~/.gitconfig.local`: git `user.email` and other per-machine git settings (included from `.gitconfig`)
- `~/.zshenv`: per-machine profile. Set `export DOTFILES_PROFILE=work` on work machines to skip personal-only setup (e.g. the personal CLI); unset means `personal`
- `~/.ssh/config`: per-machine and managed by tools (arclet, coder, OrbStack). Shared settings live in the tracked `~/.ssh/config.shared`; start each machine's `~/.ssh/config` with `Include ~/.ssh/config.shared`

> Migrating a machine that checked out the repo before `.ssh/config` was untracked: back it up first (`cp ~/.ssh/config ~/.ssh/config.bak`), `git pull`, restore it (`mv ~/.ssh/config.bak ~/.ssh/config`), then add the `Include` line at the top.

The repo's `.gitignore` is `*`, so tracking a new file needs `git add -f <file>`.

Happy coding!
