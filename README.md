## Dependencies

- Homebrew: `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`
- ohmyzsh: `sh -c "$(curl -fsSL https://raw.githubusercontent.com/robbyrussell/oh-my-zsh/master/tools/install.sh)"`

## Install

Clone onto your home directory

    git clone https://github.com/brunobispo/dotfiles ~/dotfiles

Install everything in the [Brewfile](Brewfile) (packages, terminals, fonts and [rcm](https://github.com/thoughtbot/rcm))

    brew bundle --file=~/dotfiles/Brewfile

Symlink the dotfiles

    env RCRC=$HOME/dotfiles/rcrc rcup

After this, every `rcup` runs `hooks/post-up/brew-bundle`, which keeps Homebrew in sync with the Brewfile without upgrading what is already installed.

## Optional work configuration

Keep work-specific settings in the sibling `~/work-dotfiles` project. The shell
optionally sources its `zshrc`, and Neovim imports plugins from its
`config/nvim/lua/work/plugins` directory. Set `WORK_DOTFILES_DIR` before starting
the shell or Neovim to use another location. Personal configuration also works
without this project.
