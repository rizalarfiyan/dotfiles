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

show_usage() {
  printf '%sUsage:%s %s <ACTION> [PACKAGE...|all]\n\n' "$BOLD" "$RESET" "$(basename "$0")"
  printf '%sActions:%s\n' "$BOLD" "$RESET"
  printf '  stow, install       Link packages (default action)\n'
  printf '  restow, sync        Re-link packages after changing files\n'
  printf '  delete, unlink      Remove package links\n'
  printf '  adopt               Adopt existing target files into the repo\n'
  printf '  list                List available packages\n'
  printf '  install-deps        Install common tools on Ubuntu/Debian or Arch\n'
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
        build-essential make gcc xclip python3 python3-venv)
      local apt_optional=(eza gping lazygit)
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
        direnv gping lazygit neovim base-devel xclip python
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

  # mise resolves and installs these only when the selected latest versions need updating.
  "$USER_BIN/mise" use --global go@latest node@latest

  zsh_path="$(command -v zsh || true)"
  if [[ -n "$zsh_path" && "${current_shell##*/}" != "zsh" ]]; then
    if chsh -s "$zsh_path"; then
      log_success "Default login shell changed to zsh."
    else
      log_warn "Could not change the login shell automatically; run: chsh -s '$zsh_path'"
    fi
  fi

  log_success "Initial packages installed; mise configured with global latest Go and Node.js."
  log_info "Run '$0 stow nvim zsh' to link LazyVim and the shell configuration, then start nvim."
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
