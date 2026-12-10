# Dotfiles

## Browser terminal file transfer

For ttyd with `enableTrzsz=true`, run `./manage.sh install-transfers` once
(also included in `install-deps`). This installs pinned `trz` and `tsz` binaries
in `~/.local/bin` using Go. Reload the shell or source
`~/.config/zsh/functions.zsh` to load these helpers:

```sh
upload                   # local file picker -> current VPS directory
upload ~/Downloads       # local files -> this VPS directory
upload -d                # upload a local directory
download ./report.pdf    # VPS file -> chosen local directory
download -d ./project    # download a directory recursively
```

Use desktop Chrome or Edge over HTTPS for the File System Access API.
You can also drop files onto an idle ttyd shell to upload. Transfers use the
existing terminal connection and work inside tmux. `trz` and `tsz` can be used
directly; `--help` lists all options. Existing names are renamed by default;
add `-y` only when you intend to overwrite. Keep the tab open until complete.

GNU Stow packages for a Linux workstation. `manage.sh` links each package into
`$HOME`; for example, the `nvim` package provides `~/.config/nvim`.

## First-time setup (Ubuntu/Debian or Arch)

Install the editors, file manager, and common tools with the helper:

```sh
./manage.sh install-deps
```

The helper uses apt on Ubuntu/Debian and pacman on Arch. It downloads Yazi and
Helix release binaries for both distributions. Yazi installs `yazi` and `ya`
under `~/.local/bin`. Helix installs `hx` there and its runtime under
`~/.local/share/helix/runtime`.
LazyGit also comes from its upstream GitHub release and installs to
`~/.local/bin/lazygit`.
The [Yazi installation docs](https://yazi-rs.github.io/docs/installation/)
provide the binary releases. Helix's [release instructions](https://github.com/helix-editor/helix/blob/master/book/src/install.md)
explain its runtime directory. On both distributions, it
installs mise under `~/bin` and Atuin, Starship, and Tree-sitter CLI under
`~/.local/bin`, skipping each installer when its binary is already present.
Tree-sitter CLI is downloaded from its GitHub release, so that step does not
use Node.js. mise manages the latest Go and Node.js versions globally and uses
Go to install `gopls` into `~/go/bin` for Helix. The helper offers to change
your login shell to zsh when needed. Optional packages such as `eza`, `gping`,
`resvg`, and `7zip` are skipped with a warning when missing from enabled apt
repositories.

The terminal UI palette uses One Dark Pro across Ghostty, Helix, Neovim,
LazyGit/Delta, Yazi, tmux, Starship, and btop. Neovim installs its One Dark Pro
theme through Lazy.nvim on its next launch.
Git includes the dedicated Delta theme from `~/.config/git/delta.conf`; it
provides syntax highlighting, navigable line-numbered diffs, and One Dark
Pro-inspired added/removed lines and hunk decorations.

Core package commands (Ubuntu's optional packages may not exist in every
release's enabled repositories) are:

```sh
# Ubuntu / Debian
sudo apt-get update
sudo apt-get install -y git zip unzip stow zsh curl wget fzf zoxide ripgrep \
  fd-find bat eza jq tmux direnv gping neovim build-essential make gcc \
  xclip python3 python3-venv file ffmpeg poppler-utils

# Arch Linux
sudo pacman -Syu --needed git zip unzip stow zsh curl wget fzf zoxide ripgrep \
  fd bat eza jq tmux direnv gping neovim file ffmpeg 7zip \
  poppler resvg base-devel xclip python
```

`manage.sh install-deps` downloads Yazi, Helix, and LazyGit binaries from their
upstream GitHub releases after installing system dependencies.

To roll back the Yazi/Helix binaries and config links, run:

```sh
./manage.sh delete yazi helix
rm -f "$HOME/.local/bin/yazi" "$HOME/.local/bin/ya" "$HOME/.local/bin/hx"
rm -rf "$HOME/.local/share/helix"
```

The current installer no longer adds a Yazi APT source. If an earlier version
added it, remove its source and keyring with:

```sh
sudo rm -f /etc/apt/sources.list.d/yazi.list
sudo rm -f /usr/share/keyrings/yazi-keyring.gpg
sudo apt-get update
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
./manage.sh stow nvim helix yazi zsh
nvim
```

Helix is available as `hx` or `helix`; start it with `hx` or open a file with
`hx path/to/file.go`. Its configuration uses relative line numbers, multiple
buffers, soft wrapping, automatic formatting, and the Go language server. In a
Go project, `gopls` provides completion, diagnostics, references, and
navigation. Use `:health` in Helix to inspect editor and language-server
health. The first use of `gopls` may take a moment while it indexes a project.
In normal mode, press `Space` then `=` to run the formatter (`:format`). Go
also formats on save when `gopls` is available.

Start or resume the tmux session with `tmux new-session -A -s helix`, then
launch `hx` inside it. From Helix, press `Space` then `t` to toggle the
bottom terminal. While typing in the terminal, press the tmux prefix
(`Ctrl-a` with this repo's config) then `t` to hide it. Hiding moves the
pane to a background window and keeps the shell and running commands alive.
Press `Space` then `t` again in Helix to bring the same pane back. To leave
the whole session running, press `Ctrl-a` then `d` and run the same tmux
command to reattach later.

From Helix, press `Space` then `l` to open LazyGit in a tmux popup in Helix's
working directory. Press `q` in LazyGit to close it and return to Helix.
For an open session, reload these bindings with `Ctrl-a` then `r` in tmux
and `:config-reload` in Helix.
In LazyGit, move through panels with the arrow keys or `j`/`k`; press `?` for
the current panel's key list. In the Files panel, `Space` stages or unstages
the selected file, `a` stages all files, and `c` commits staged changes. Use
`p` to pull and `P` to push.

Helix uses modal editing. Press `i` to insert text, `Esc` to return to normal
mode, and `:w` / `:q` to save / quit. Press `?` in the editor for the built-in
key reference. Common commands include `w`/`b` for word movement, `x` to select
a line, `d` to delete the selection, `y` to copy it, `p` to paste, and `/` to
search.

Start Yazi with `yazi` in the current directory. Use arrow keys or
`h`/`j`/`k`/`l` to navigate; `Enter` opens a file or directory, `q` quits,
`/` searches, `.` toggles hidden files, and `Space` selects a file. Press `?`
inside Yazi for its full key reference. This config shows hidden files by
default, displays file sizes in the list, and uses a One Dark palette shared
with Helix, LazyGit, Delta, Ghostty, tmux, and the system monitor.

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
