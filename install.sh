#!/usr/bin/env bash
# Set up these dotfiles on a machine: system packages, Neovim, kitty, JetBrainsMono Nerd Font,
# then symlink every config into place. Safe to re-run; anything it would replace is moved to
# ~/.dotfiles-backup/<timestamp>/ first.
#
#   ./install.sh               install everything
#   ./install.sh --links-only  only (re)create the symlinks
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
LOCAL="$HOME/.local"
BACKED_UP=

# "path in repo:path under \$HOME"
LINKS=(
    "nvim:.config/nvim"
    "kitty/kitty.conf:.config/kitty/kitty.conf"
    "tmux:.config/tmux"
    "bash/bashrc:.bashrc"
    "bash/bash_profile:.bash_profile"
    "bash/profile:.profile"
    "git/gitconfig:.gitconfig"
    "git/ignore:.config/git/ignore"
    "vim/vimrc:.vimrc"
    "nano/nanorc:.nanorc"
    "btop/btop.conf:.config/btop/btop.conf"
    "qutebrowser/config.py:.config/qutebrowser/config.py"
    "waybar/config.jsonc:.config/waybar/config.jsonc"
    "waybar/style.css:.config/waybar/style.css"
    "caelestia/hypr-user.lua:.config/caelestia/hypr-user.lua"
    "caelestia/hypr-vars.lua:.config/caelestia/hypr-vars.lua"
    "caelestia/cli.json:.config/caelestia/cli.json"
    "caelestia/templates:.config/caelestia/templates"
    "quickshell/overview:.config/quickshell/overview"
)

# Copied once instead of linked: these get rewritten in place by bar-mode and idle-sync
# (idle-sync replaces the file atomically, which would turn a symlink into a plain file)
SEEDS=(
    "caelestia/shell.json:.config/caelestia/shell.json"
)

APT_PACKAGES=(
    git curl tar xz-utils unzip make gcc ripgrep fd-find fzf jq
    xclip wl-clipboard tree-sitter-cli fontconfig tmux zoxide btop
)

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }

backup() {
    local rel=${1#"$HOME"/}
    mkdir -p "$(dirname "$BACKUP/$rel")"
    mv "$1" "$BACKUP/$rel"
    BACKED_UP=1
    echo "    backed up ~/$rel"
}

link() {
    local src="$DOTFILES/$1" dest="$HOME/$2"
    if [ "$(readlink "$dest" 2>/dev/null)" = "$src" ]; then
        return
    fi
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        backup "$dest"
    fi
    mkdir -p "$(dirname "$dest")"
    ln -s "$src" "$dest"
    echo "    ~/$2 -> $1"
}

seed() {
    local src="$DOTFILES/$1" dest="$HOME/$2"
    [ -e "$dest" ] && return
    mkdir -p "$(dirname "$dest")"
    cp "$src" "$dest"
    echo "    copied $1 to ~/$2"
}

install_links() {
    info "Linking dotfiles from $DOTFILES"
    local entry script
    for entry in "${LINKS[@]}"; do
        link "${entry%%:*}" "${entry#*:}"
    done
    for entry in "${SEEDS[@]}"; do
        seed "${entry%%:*}" "${entry#*:}"
    done
    for script in "$DOTFILES"/bin/*; do
        link "bin/$(basename "$script")" ".local/bin/$(basename "$script")"
    done

    if [ ! -e "$HOME/.bashrc.local" ]; then
        printf '%s\n' "# Machine-specific settings and secrets, sourced at the end of ~/.bashrc." \
            "# Not tracked in the dotfiles repo." > "$HOME/.bashrc.local"
        chmod 600 "$HOME/.bashrc.local"
        echo "    created ~/.bashrc.local"
    fi
    if [ -n "$BACKED_UP" ]; then
        info "Replaced files were moved to $BACKUP"
    fi
}

install_packages() {
    if ! command -v apt-get >/dev/null; then
        warn "apt-get not found; install these yourself: ${APT_PACKAGES[*]}"
        return
    fi
    local pkg available=()
    for pkg in "${APT_PACKAGES[@]}"; do
        if apt-cache show "$pkg" >/dev/null 2>&1; then
            available+=("$pkg")
        else
            warn "package $pkg is not available here, skipping"
        fi
    done
    info "Installing packages: ${available[*]}"
    sudo apt-get update
    sudo apt-get install -y "${available[@]}"

    # Debian/Ubuntu ship fd as fdfind
    if ! command -v fd >/dev/null && command -v fdfind >/dev/null; then
        mkdir -p "$LOCAL/bin"
        ln -sf "$(command -v fdfind)" "$LOCAL/bin/fd"
    fi
}

install_neovim() {
    # init.lua uses vim.pack, which needs Neovim 0.12+
    local nvim minor
    nvim=$(PATH="$LOCAL/nvim-linux-x86_64/bin:$LOCAL/nvim-linux-arm64/bin:$PATH" command -v nvim || true)
    if [ -n "$nvim" ]; then
        minor=$("$nvim" --version | head -n 1 | sed -E 's/^NVIM v0\.([0-9]+).*/\1/')
        if [ "$minor" -ge 12 ] 2>/dev/null; then
            info "Neovim already installed ($("$nvim" --version | head -n 1))"
            return
        fi
    fi

    local arch
    case "$(uname -m)" in
        x86_64) arch=x86_64 ;;
        aarch64 | arm64) arch=arm64 ;;
        *) warn "no Neovim release for $(uname -m); install Neovim 0.12+ yourself"; return ;;
    esac
    info "Installing the latest Neovim release to $LOCAL/nvim-linux-$arch"
    rm -rf "$LOCAL/nvim-linux-$arch"
    mkdir -p "$LOCAL/bin"
    curl -fsSL "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$arch.tar.gz" | tar -xz -C "$LOCAL"
    ln -sf "$LOCAL/nvim-linux-$arch/bin/nvim" "$LOCAL/bin/nvim"
}

install_kitty() {
    if [ -x "$LOCAL/kitty.app/bin/kitty" ]; then
        info "kitty already installed"
        return
    fi
    info "Installing kitty to $LOCAL/kitty.app"
    curl -fsSL https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin launch=n

    # Desktop integration, as in https://sw.kovidgoyal.net/kitty/binary/#desktop-integration-on-linux
    mkdir -p "$LOCAL/bin" "$LOCAL/share/applications"
    ln -sf "$LOCAL/kitty.app/bin/kitty" "$LOCAL/kitty.app/bin/kitten" "$LOCAL/bin/"
    cp "$LOCAL/kitty.app/share/applications/kitty.desktop" "$LOCAL/kitty.app/share/applications/kitty-open.desktop" \
        "$LOCAL/share/applications/"
    sed -i "s|Icon=kitty|Icon=$LOCAL/kitty.app/share/icons/hicolor/256x256/apps/kitty.png|g" "$LOCAL"/share/applications/kitty*.desktop
    sed -i "s|Exec=kitty|Exec=$LOCAL/kitty.app/bin/kitty|g" "$LOCAL"/share/applications/kitty*.desktop
    echo kitty.desktop > "$HOME/.config/xdg-terminals.list"
}

install_font() {
    # kitty.conf uses "JetBrainsMono Nerd Font"
    if command -v fc-list >/dev/null && fc-list | grep -q "JetBrainsMono Nerd Font"; then
        info "JetBrainsMono Nerd Font already installed"
        return
    fi
    local dir="$LOCAL/share/fonts/JetBrainsMonoNerdFont"
    info "Installing JetBrainsMono Nerd Font to $dir"
    mkdir -p "$dir"
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C "$dir"
    fc-cache -f "$dir" >/dev/null
}

case "${1:-}" in
    "")
        install_packages
        install_neovim
        install_kitty
        install_font
        install_links
        ;;
    --links-only) install_links ;;
    -h | --help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1 (see --help)" >&2; exit 1 ;;
esac

info "Done. Open a new shell; Neovim installs its plugins (pinned in nvim/nvim-pack-lock.json) on first launch."
