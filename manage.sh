#!/usr/bin/env bash
# GNU Stow dotfiles manager.

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${HOME}"
LOCAL_BIN="${HOME}/.local/bin"
USER_BIN="${HOME}/bin"
IGNORED_DIRS=(".git" ".github" ".vscode" ".agents" ".aws" ".codex" "docs" "scripts")

# Keep logs readable in terminals and plain when piped, redirected, or NO_COLOR is set.
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; BLUE=$'\033[0;34m'
  YELLOW=$'\033[0;33m'; BOLD=$'\033[1m'; RESET=$'\033[0m'
else
  RED=''; GREEN=''; BLUE=''; YELLOW=''; BOLD=''; RESET=''
fi

log_info()    { printf '%s[INFO]%s %s\n' "$BLUE" "$RESET" "$*"; }
log_success() { printf '%s[ OK ]%s %s\n' "$GREEN" "$RESET" "$*"; }
log_warn()    { printf '%s[WARN]%s %s\n' "$YELLOW" "$RESET" "$*" >&2; }
log_error()   { printf '%s[ERR ]%s %s\n' "$RED" "$RESET" "$*" >&2; }

install_atuin() {
  local platform temp_dir binary
  if [[ -x "$LOCAL_BIN/atuin" ]]; then
    log_info "Atuin is already installed in $LOCAL_BIN; skipping."
    return 0
  fi
  case "$(uname -m)" in
    x86_64) platform="x86_64-unknown-linux-gnu" ;;
    aarch64|arm64) platform="aarch64-unknown-linux-gnu" ;;
    *) log_error "Atuin's release binary is not available for $(uname -m)."; return 1 ;;
  esac
  temp_dir="$(mktemp -d)"
  curl -fsSL "https://github.com/atuinsh/atuin/releases/latest/download/atuin-${platform}.tar.gz" \
    -o "$temp_dir/atuin.tar.gz"
  tar -xzf "$temp_dir/atuin.tar.gz" -C "$temp_dir"
  binary="$(find "$temp_dir" -type f -name atuin -print -quit)"
  if [[ -z "$binary" ]]; then
    rm -rf "$temp_dir"
    log_error "Could not find the Atuin binary in its release archive."
    return 1
  fi
  install -m 755 "$binary" "$LOCAL_BIN/atuin"
  rm -rf "$temp_dir"
  log_success "Installed Atuin to $LOCAL_BIN/atuin."
}

install_starship() {
  if [[ -x "$LOCAL_BIN/starship" ]]; then
    log_info "Starship is already installed in $LOCAL_BIN; skipping."
    return 0
  fi
  curl -sS https://starship.rs/install.sh | sh -s -- -y -b "$LOCAL_BIN"
  log_success "Installed Starship to $LOCAL_BIN/starship."
}

install_tree_sitter() {
  local arch temp_dir binary
  if [[ -x "$LOCAL_BIN/tree-sitter" ]]; then
    log_info "Tree-sitter CLI is already installed in $LOCAL_BIN; skipping."
    return 0
  fi
  case "$(uname -m)" in
    x86_64) arch="x64" ;;
    aarch64|arm64) arch="arm64" ;;
    *) log_error "Tree-sitter CLI release binaries are not available for $(uname -m)."; return 1 ;;
  esac
  temp_dir="$(mktemp -d)"
  curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-cli-linux-${arch}.zip" \
    -o "$temp_dir/tree-sitter.zip"
  unzip -q "$temp_dir/tree-sitter.zip" -d "$temp_dir"
  binary="$(find "$temp_dir" -type f -name tree-sitter -print -quit)"
  if [[ -z "$binary" ]]; then
    rm -rf "$temp_dir"
    log_error "Could not find the Tree-sitter binary in its release archive."
    return 1
  fi
  install -m 755 "$binary" "$LOCAL_BIN/tree-sitter"
  rm -rf "$temp_dir"
  log_success "Installed Tree-sitter CLI to $LOCAL_BIN/tree-sitter."
}

install_helix() {
  local arch asset_url temp_dir archive_dir binary
  if [[ -x "$LOCAL_BIN/hx" ]]; then
    log_info "Helix is already installed in $LOCAL_BIN; skipping its release download."
    return 0
  fi
  case "$(uname -m)" in
    x86_64) arch="x86_64" ;;
    aarch64|arm64) arch="aarch64" ;;
    *) log_error "Helix release binaries are not available for $(uname -m)."; return 1 ;;
  esac
  asset_url="$(curl -fsSL https://api.github.com/repos/helix-editor/helix/releases/latest | \
    jq -r --arg arch "$arch" '[.assets[] | select(.name | test($arch + "-linux\\.tar\\.xz$"))][0].browser_download_url // empty')"
  [[ -n "$asset_url" ]] || { log_error "No Helix Linux release archive was found for $arch."; return 1; }
  temp_dir="$(mktemp -d)"
  curl -fsSL "$asset_url" -o "$temp_dir/helix.tar.xz"
  mkdir -p "$temp_dir/extract" "$LOCAL_BIN" "$HOME/.local/share/helix"
  tar -xJf "$temp_dir/helix.tar.xz" -C "$temp_dir/extract"
  archive_dir="$(find "$temp_dir/extract" -type d -name runtime -print -quit)"
  [[ -n "$archive_dir" ]] || { rm -rf "$temp_dir"; log_error "Helix archive has no runtime directory."; return 1; }
  binary="$(find "${archive_dir%/runtime}" -type f -name hx -print -quit)"
  [[ -n "$binary" ]] || { rm -rf "$temp_dir"; log_error "Helix archive has no hx executable."; return 1; }
  install -m 755 "$binary" "$LOCAL_BIN/hx"
  ln -sfn "$archive_dir" "$HOME/.local/share/helix/runtime"
  rm -rf "$temp_dir"
  log_success "Installed Helix and its runtime from the official GitHub release."
}

install_delta() {
  local arch asset_arch asset_url temp_dir binary
  if command -v delta >/dev/null 2>&1; then
    log_info "Delta is already installed; skipping its release download."
    return 0
  fi
  case "$(uname -m)" in
    x86_64) arch="x86_64"; asset_arch="x86_64" ;;
    aarch64|arm64) arch="aarch64"; asset_arch="aarch64" ;;
    *) log_error "Delta release binaries are not available for $(uname -m)."; return 1 ;;
  esac
  asset_url="$(curl -fsSL https://api.github.com/repos/dandavison/delta/releases/latest | \
    jq -r --arg arch "$asset_arch" '[.assets[] | select(.name | test("linux.*\\.tar\\.gz$"; "i")) | select(.name | test($arch))][0].browser_download_url // empty')"
  [[ -n "$asset_url" ]] || { log_error "No Delta Linux release archive was found for $arch."; return 1; }
  temp_dir="$(mktemp -d)"
  curl -fsSL "$asset_url" -o "$temp_dir/delta.tar.gz"
  tar -xzf "$temp_dir/delta.tar.gz" -C "$temp_dir"
  binary="$(find "$temp_dir" -type f -name delta -perm -u+x -print -quit)"
  if [[ -z "$binary" ]]; then
    rm -rf "$temp_dir"
    log_error "Could not find the Delta executable in its release archive."
    return 1
  fi
  install -m 755 "$binary" "$LOCAL_BIN/delta"
  rm -rf "$temp_dir"
  log_success "Installed Delta from its official GitHub release to $LOCAL_BIN/delta."
}

install_yazi() {
  local arch asset_url temp_dir binary
  if [[ -x "$LOCAL_BIN/yazi" && -x "$LOCAL_BIN/ya" ]]; then
    log_info "Yazi is already installed in $LOCAL_BIN; skipping its release download."
    return 0
  fi
  case "$(uname -m)" in
    x86_64) arch="x86_64" ;;
    aarch64|arm64) arch="aarch64" ;;
    *) log_error "Yazi release binaries are not available for $(uname -m)."; return 1 ;;
  esac
  asset_url="$(curl -fsSL https://api.github.com/repos/sxyazi/yazi/releases/latest | \
    jq -r --arg arch "$arch" '[.assets[] | select(.name | test("yazi-" + $arch + "-unknown-linux-musl\\.zip$"))][0].browser_download_url // empty')"
  [[ -n "$asset_url" ]] || { log_error "No Yazi Linux release archive was found for $arch."; return 1; }
  temp_dir="$(mktemp -d)"
  curl -fsSL "$asset_url" -o "$temp_dir/yazi.zip"
  unzip -q "$temp_dir/yazi.zip" -d "$temp_dir"
  for binary in yazi ya; do
    local source
    source="$(find "$temp_dir" -type f -name "$binary" -print -quit)"
    if [[ -z "$source" ]]; then
      rm -rf "$temp_dir"
      log_error "Could not find '$binary' in the Yazi release archive."
      return 1
    fi
    install -m 755 "$source" "$LOCAL_BIN/$binary"
  done
  rm -rf "$temp_dir"
  log_success "Installed Yazi and ya from the official GitHub release."
}

install_lazygit() {
  local arch asset_url temp_dir binary
  if [[ -x "$LOCAL_BIN/lazygit" ]]; then
    log_info "LazyGit is already installed in $LOCAL_BIN; skipping its release download."
    return 0
  fi
  case "$(uname -m)" in
    x86_64) arch="x86_64" ;;
    aarch64|arm64) arch="arm64" ;;
    *) log_error "LazyGit release binaries are not available for $(uname -m)."; return 1 ;;
  esac
  asset_url="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest | \
    jq -r --arg arch "$arch" '[.assets[] | select(.name | test("linux.*\\.tar\\.gz$"; "i")) | select(.name | test($arch; "i"))][0].browser_download_url // empty')"
  [[ -n "$asset_url" ]] || { log_error "No LazyGit Linux release archive was found for $arch."; return 1; }
  temp_dir="$(mktemp -d)"
  curl -fsSL "$asset_url" -o "$temp_dir/lazygit.tar.gz"
  tar -xzf "$temp_dir/lazygit.tar.gz" -C "$temp_dir"
  binary="$(find "$temp_dir" -type f -name lazygit -perm -u+x -print -quit)"
  if [[ -z "$binary" ]]; then
    rm -rf "$temp_dir"
    log_error "Could not find the LazyGit executable in its release archive."
    return 1
  fi
  install -m 755 "$binary" "$LOCAL_BIN/lazygit"
  rm -rf "$temp_dir"
  log_success "Installed LazyGit from its official GitHub release."
}

install_nerd_font() {
  local font temp_dir font_dir archive
  for font in JetBrainsMono FiraCode; do
    font_dir="$HOME/.local/share/fonts/NerdFonts/$font"
    if [[ -d "$font_dir" ]] && find "$font_dir" -type f \( -name '*.ttf' -o -name '*.otf' \) -print -quit | grep -q .; then
      log_info "$font Nerd Font is already installed; skipping its release download."
      continue
    fi
    temp_dir="$(mktemp -d)"
    archive="$temp_dir/$font.tar.xz"
    mkdir -p "$font_dir"
    curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$font.tar.xz" -o "$archive"
    tar -xJf "$archive" -C "$font_dir"
    rm -rf "$temp_dir"
    log_success "Installed $font Nerd Font to $font_dir."
  done
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$HOME/.local/share/fonts/NerdFonts"
  fi
  log_info "Restart terminal applications after installing fonts."
}

show_usage() {
  printf '%sUsage:%s %s <ACTION> [PACKAGE...|all]\n\n' "$BOLD" "$RESET" "$(basename "$0")"
  printf '%sActions:%s\n' "$BOLD" "$RESET"
  printf '  stow, install       Link packages (default action)\n'
  printf '  restow, sync        Re-link packages after changing files\n'
  printf '  delete, unlink      Remove package links\n'
  printf '  adopt               Adopt existing target files into the repo\n'
  printf '  list                List available packages\n'
  printf '  install-deps        Install common tools on Ubuntu/Debian or Arch\n'
  printf '  install-transfers   Install ttyd browser upload/download tools\n'
  printf '  help                Show this help\n\n'
  printf '%sExamples:%s\n' "$BOLD" "$RESET"
  printf '  %s stow all\n  %s restow zsh nvim\n  %s delete git tmux\n  %s install-deps\n' \
    "$(basename "$0")" "$(basename "$0")" "$(basename "$0")" "$(basename "$0")"
}

get_all_packages() {
  local dir pkg ignored skip
  for dir in "$DOTFILES_DIR"/*/; do
    [[ -d "$dir" ]] || continue
    pkg="${dir%/}"
    pkg="${pkg##*/}"
    skip=0
    for ignored in "${IGNORED_DIRS[@]}"; do
      [[ "$pkg" == "$ignored" ]] && { skip=1; break; }
    done
    (( skip == 0 )) && printf '%s\n' "$pkg"
  done
}

check_stow() {
  if ! command -v stow >/dev/null 2>&1; then
    log_error "GNU Stow is missing. Install it with: sudo apt install stow (Ubuntu/Debian) or sudo pacman -S stow (Arch)."
    exit 1
  fi
}

install_deps() {
  local id="" pkg zsh_path current_shell="${SHELL:-}"
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    id="${ID:-} ${ID_LIKE:-}"
  fi
  case "${id,,}" in
    *ubuntu*|*debian*)
      command -v apt-get >/dev/null 2>&1 || { log_error "apt-get was not found."; return 1; }
      log_info "Installing base packages and available command-line tools with apt."
      sudo apt-get update
      local apt_packages=(git zip unzip stow zsh curl wget fzf zoxide ripgrep fd-find bat jq tmux direnv neovim \
        build-essential make gcc xclip python3 python3-venv file ffmpeg poppler-utils fontconfig)
      local apt_optional=(eza gping resvg 7zip)
      for pkg in "${apt_optional[@]}"; do
        if apt-cache show "$pkg" >/dev/null 2>&1; then
          apt_packages+=("$pkg")
        else
          log_warn "'$pkg' is not available in the configured apt repositories; skipping it."
        fi
      done
      sudo apt-get install -y "${apt_packages[@]}"
      # Debian/Ubuntu use different executable names for these two packages.
      mkdir -p "$LOCAL_BIN"
      if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
        ln -sf "$(command -v fdfind)" "$LOCAL_BIN/fd"
      fi
      if ! command -v bat >/dev/null 2>&1 && command -v batcat >/dev/null 2>&1; then
        ln -sf "$(command -v batcat)" "$LOCAL_BIN/bat"
      fi
      ;;
    *arch*)
      command -v pacman >/dev/null 2>&1 || { log_error "pacman was not found."; return 1; }
      log_info "Installing base packages and command-line tools with pacman."
      sudo pacman -Syu --needed git zip unzip stow zsh curl wget fzf zoxide ripgrep fd bat eza jq tmux \
        direnv gping neovim file ffmpeg 7zip poppler resvg fontconfig base-devel xclip python
      ;;
    *)
      log_error "Unsupported distribution. Install stow, neovim, git, a C toolchain, Node.js, Python, and Go with your package manager."
      return 1
      ;;
  esac

  mkdir -p "$LOCAL_BIN" "$USER_BIN"
  # Keep mise in ~/bin and avoid reinstalling it when already present there.
  if [[ -x "$USER_BIN/mise" ]]; then
    log_info "mise is already installed in $USER_BIN; skipping its installer."
  else
    curl -fsSL https://mise.run | MISE_INSTALL_PATH="$USER_BIN/mise" sh
  fi
  install_atuin
  install_starship
  install_tree_sitter
  install_yazi
  install_helix
  install_lazygit
  install_delta
  install_nerd_font

  # mise resolves and installs these only when the selected latest versions need updating.
  "$USER_BIN/mise" use --global go@latest node@latest
  "$USER_BIN/mise" exec -- go install golang.org/x/tools/gopls@latest
  bash "$DOTFILES_DIR/scripts/install-terminal-transfer.sh"

  zsh_path="$(command -v zsh || true)"
  if [[ -n "$zsh_path" && "${current_shell##*/}" != "zsh" ]]; then
    if chsh -s "$zsh_path"; then
      log_success "Default login shell changed to zsh."
    else
      log_warn "Could not change the login shell automatically; run: chsh -s '$zsh_path'"
    fi
  fi

  log_success "Initial packages installed; mise configured with global latest Go and Node.js, and gopls installed."
  log_info "Run '$0 stow nvim helix yazi zsh' to link editor, file manager, and shell configuration."
}

setup_directories() {
  mkdir -p "$TARGET_DIR/.config" "$TARGET_DIR/.local/bin" "$TARGET_DIR/.local/share" "$TARGET_DIR/.local/state" "$TARGET_DIR/.ssh"
  chmod 700 "$TARGET_DIR/.ssh"
}

main() {
  if [[ $# -eq 0 ]]; then show_usage; return 2; fi
  local action="$1"
  shift

  case "$action" in
    help|-h|--help) show_usage; return 0 ;;
    install-deps|deps) install_deps; return ;;
    install-transfers) bash "$DOTFILES_DIR/scripts/install-terminal-transfer.sh"; return ;;
    list)
      local packages=()
      mapfile -t packages < <(get_all_packages)
      log_info "Available packages in $DOTFILES_DIR:"
      if ((${#packages[@]} == 0)); then printf '  (none)\n'; else printf '  %s\n' "${packages[@]}"; fi
      return 0
      ;;
  esac

  check_stow
  local flags=(-v -t "$TARGET_DIR") need_dirs=1
  case "$action" in
    stow|install) ;;
    restow|sync) flags+=(-R) ;;
    delete|unlink) flags+=(-D); need_dirs=0 ;;
    adopt) flags+=(--adopt); log_warn "Adopting target files from $TARGET_DIR into $DOTFILES_DIR." ;;
    *) log_error "Unknown action: $action"; show_usage; return 2 ;;
  esac

  local packages=() pkg failed=0
  if [[ $# -eq 0 || ( $# -eq 1 && "$1" == all ) ]]; then
    mapfile -t packages < <(get_all_packages)
  else
    for pkg in "$@"; do
      if [[ "$pkg" == all ]]; then
        log_error "'all' cannot be combined with individual package names."; return 2
      fi
      packages+=("$pkg")
    done
  fi
  ((${#packages[@]} > 0)) || { log_error "No packages found to process."; return 1; }
  (( need_dirs == 0 )) || setup_directories

  cd "$DOTFILES_DIR"
  log_info "Running '$action' for: ${packages[*]}"
  for pkg in "${packages[@]}"; do
    if [[ -d "$DOTFILES_DIR/$pkg" ]]; then
      log_info "Processing $pkg"
      stow "${flags[@]}" "$pkg" || failed=1
    else
      log_error "Package '$pkg' does not exist in $DOTFILES_DIR."
      failed=1
    fi
  done
  (( failed == 0 )) || return 1
  log_success "Finished '$action'."
}

main "$@"
