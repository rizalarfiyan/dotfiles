# Dotfiles

GNU Stow packages for a Linux workstation. `manage.sh` links each package into
`$HOME`; for example, the `nvim` package provides `~/.config/nvim`.

## First-time setup (Ubuntu/Debian or Arch)

Install the editor and common tools with the helper:

```sh
./manage.sh install-deps
```

The helper uses apt on Ubuntu/Debian and pacman on Arch. On both distributions,
it installs mise under `~/bin` and Atuin, Starship, and Tree-sitter CLI under
`~/.local/bin`, skipping each installer when its binary is already present.
Tree-sitter CLI is downloaded from its GitHub release, so that step does not
use Node.js. mise manages the latest Go and Node.js versions globally. The
helper offers to change your login shell to zsh when needed. On Ubuntu, `eza`,
`gping`, and `lazygit` are skipped with a warning if they are missing from the
enabled apt repositories.

Core package commands (Ubuntu's optional packages may not exist in every
release's enabled repositories) are:

```sh
# Ubuntu / Debian
sudo apt-get update
sudo apt-get install -y git zip unzip stow zsh curl wget fzf zoxide ripgrep \
  fd-find bat eza jq tmux direnv gping lazygit neovim build-essential make gcc \
  xclip python3 python3-venv

# Arch Linux
sudo pacman -Syu --needed git zip unzip stow zsh curl wget fzf zoxide ripgrep \
  fd bat eza jq tmux direnv gping lazygit neovim base-devel xclip python
```

The helper installs Atuin, Starship, and Tree-sitter under `~/.local/bin`, and
mise under `~/bin`; both directories are in this repository's zsh PATH. To
configure mise manually and set global latest Go and Node.js:

```sh
mkdir -p "$HOME/bin"
curl -fsSL https://mise.run | MISE_INSTALL_PATH="$HOME/bin/mise" sh
"$HOME/bin/mise" use --global go@latest node@latest
```

LazyVim currently requires [Neovim 0.11.2 or newer built with LuaJIT](https://github.com/LazyVim/LazyVim#requirements).
Some Ubuntu/Debian repositories provide older Neovim packages, so check
`nvim --version` after installing and use a current Neovim release if needed.
LazyVim's first launch downloads plugins and language tools, so it needs network
access. Its Treesitter setup also needs a C compiler and the `tree-sitter` CLI;
it can try to install the CLI itself. The
[LazyVim Go extra](https://www.lazyvim.org/extras/lang/go) configures `gopls`,
formatting/import tools, linting, and Go debugging through LazyVim/Mason. Go
itself is installed by the commands above.

## Link the configuration

```sh
./manage.sh stow nvim zsh
nvim
```

Other packages can be linked individually or together:

```sh
./manage.sh list
./manage.sh stow zsh git tmux
./manage.sh restow all
./manage.sh delete tmux
```

`adopt` moves matching files from the target into the package before linking;
review your working tree after using it:

```sh
./manage.sh adopt nvim
```

Run `./manage.sh help` for the full command list. Color is enabled only for a
terminal and can be disabled with `NO_COLOR=1`.
