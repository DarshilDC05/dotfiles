#!/usr/bin/env bash
# Set up these dotfiles on a machine: each component installs its dependencies (apt, npm),
# the program itself where needed, and symlinks its config. Safe to re-run; anything it would
# replace is moved to ~/.dotfiles-backup/<timestamp>/ first.
#
#   ./install.sh                    install everything
#   ./install.sh <component>...     install only these, e.g. ./install.sh nvim tmux bash
#   ./install.sh links              only (re)create every symlink, install nothing
#   ./install.sh --list             list components and groups
#
# Components run in a fixed order whatever order they are given in. Their apt dependencies
# are installed together first (asks for sudo).
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
LOCAL="$HOME/.local"
NPM_PREFIX="$HOME/.npm-global" # bashrc puts its bin on PATH
BACKED_UP=

# Components in the order they run, with a description for --list
COMPONENTS=(
    "packages:general CLI tools (see APT_DEPS[packages])"
    "nvim:Neovim 0.12+ (if missing), LSP/plugin build deps, tree-sitter CLI, config"
    "kitty:kitty (if missing), JetBrainsMono Nerd Font, kitty.conf"
    "font:JetBrainsMono Nerd Font only"
    "tmux:tmux and its config"
    "bash:bashrc, bash_profile, profile (+ fzf, zoxide), empty ~/.bashrc.local"
    "git:git, gitconfig and global git ignore"
    "vim:vim and vimrc"
    "nano:nano and nanorc"
    "btop:btop and btop.conf"
    "qutebrowser:qutebrowser and config.py"
    "waybar:waybar config and style (waybar itself not installed)"
    "caelestia:Caelestia user overrides and templates; seeds shell.json"
    "quickshell:Super+Tab overview / Alt+Tab switcher config"
    "bin:helper scripts (desktop, cpp-new) into ~/.local/bin"
)

# Shorthands that expand to several components
declare -A ALIASES=(
    [all]="packages nvim kitty font tmux bash git vim nano btop qutebrowser waybar caelestia quickshell bin"
    [links]="nvim kitty tmux bash git vim nano btop qutebrowser waybar caelestia quickshell bin"
    [terminal]="packages nvim kitty tmux bash git"
    [desktop]="waybar caelestia quickshell bin"
)

# apt packages each component needs. Hyprland/Caelestia components list none: that desktop
# (Hyprland, Quickshell, Caelestia, waybar, grim/slurp...) is installed separately, and the
# waybar apt package enables a user service that breaks GNOME.
declare -A APT_DEPS=(
    [packages]="git curl jq ripgrep fd-find fzf xclip wl-clipboard zoxide tmux btop"
    # Mason: git curl unzip tar gzip, nodejs for pyright; markdown-preview: nodejs (npm install
    # runs from nvim/lua/config/pack.lua); telescope-fzf-native and LuaSnip:
    # make gcc; treesitter parsers: gcc (CLI comes from npm); telescope: ripgrep fd;
    # clipboard: xclip wl-clipboard; C/C++ debugging (plugins/debug.lua): gdb;
    # images in markdown (snacks.nvim, plugins/markdown.lua): imagemagick;
    # C++ projects (plugins/cmake.lua, bin/cpp-new): g++ cmake ninja-build
    [nvim]="git curl tar gzip unzip make gcc g++ cmake ninja-build ripgrep fd-find xclip wl-clipboard nodejs python3-venv gdb imagemagick"
    [kitty]="curl xz-utils fontconfig"
    [font]="curl xz-utils fontconfig"
    [tmux]="tmux git"
    [bash]="fzf zoxide"
    [git]="git"
    [vim]="vim"
    [nano]="nano"
    [btop]="btop"
    [qutebrowser]="qutebrowser"
)

# "path in repo:path under $HOME", per component
declare -A LINKS=(
    [nvim]="nvim:.config/nvim"
    [kitty]="kitty/kitty.conf:.config/kitty/kitty.conf"
    [tmux]="tmux:.config/tmux"
    [bash]="bash/bashrc:.bashrc bash/bash_profile:.bash_profile bash/profile:.profile"
    [git]="git/gitconfig:.gitconfig git/ignore:.config/git/ignore"
    [vim]="vim/vimrc:.vimrc"
    [nano]="nano/nanorc:.nanorc"
    [btop]="btop/btop.conf:.config/btop/btop.conf"
    [qutebrowser]="qutebrowser/config.py:.config/qutebrowser/config.py"
    [waybar]="waybar/config.jsonc:.config/waybar/config.jsonc waybar/style.css:.config/waybar/style.css"
    [caelestia]="caelestia/hypr-user.lua:.config/caelestia/hypr-user.lua caelestia/hypr-vars.lua:.config/caelestia/hypr-vars.lua caelestia/cli.json:.config/caelestia/cli.json caelestia/templates:.config/caelestia/templates"
    [quickshell]="quickshell/overview:.config/quickshell/overview"
)

# Copied once instead of linked: these get rewritten in place by bar-mode and idle-sync
# (idle-sync replaces the file atomically, which would turn a symlink into a plain file)
declare -A SEEDS=(
    [caelestia]="caelestia/shell.json:.config/caelestia/shell.json"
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

# Link (and seed) the configs of one component
install_config() {
    local name=$1 entry script
    info "Linking $name"
    for entry in ${LINKS[$name]:-}; do
        link "${entry%%:*}" "${entry#*:}"
    done
    for entry in ${SEEDS[$name]:-}; do
        seed "${entry%%:*}" "${entry#*:}"
    done
    case $name in
        bin)
            for script in "$DOTFILES"/bin/*; do
                link "bin/$(basename "$script")" ".local/bin/$(basename "$script")"
            done
            ;;
        bash)
            if [ ! -e "$HOME/.bashrc.local" ]; then
                printf '%s\n' "# Machine-specific settings and secrets, sourced at the end of ~/.bashrc." \
                    "# Not tracked in the dotfiles repo." > "$HOME/.bashrc.local"
                chmod 600 "$HOME/.bashrc.local"
                echo "    created ~/.bashrc.local"
            fi
            ;;
    esac
}

install_apt() {
    [ $# -gt 0 ] || return 0
    if ! command -v apt-get >/dev/null; then
        warn "apt-get not found; install these yourself: $*"
        return
    fi
    local pkg available=()
    for pkg in "$@"; do
        if apt-cache show "$pkg" >/dev/null 2>&1; then
            available+=("$pkg")
        else
            warn "package $pkg is not available here, skipping"
        fi
    done
    info "Installing apt packages: ${available[*]}"
    sudo apt-get update
    sudo apt-get install -y "${available[@]}"

    # Debian/Ubuntu ship fd as fdfind
    if ! command -v fd >/dev/null && command -v fdfind >/dev/null; then
        mkdir -p "$LOCAL/bin"
        ln -sf "$(command -v fdfind)" "$LOCAL/bin/fd"
    fi
}

install_npm() {
    # NodeSource's nodejs bundles npm and conflicts with Ubuntu's npm package, so only add
    # Ubuntu's when npm is still missing after nodejs is in
    if ! command -v npm >/dev/null; then
        install_apt npm
    fi
}

install_tree_sitter() {
    # nvim-treesitter (main branch) builds parsers with the tree-sitter CLI 0.25+;
    # Ubuntu's tree-sitter-cli package is too old, so take it from npm
    local ts version minor
    ts=$(PATH="$NPM_PREFIX/bin:$PATH" command -v tree-sitter || true)
    if [ -n "$ts" ]; then
        version=$("$ts" --version | awk '{print $2}')
        minor=$(echo "$version" | cut -d. -f2)
        if [ "${version%%.*}" -gt 0 ] 2>/dev/null || [ "$minor" -ge 25 ] 2>/dev/null; then
            info "tree-sitter CLI already installed ($version)"
            return
        fi
    fi
    install_npm
    if ! command -v npm >/dev/null; then
        warn "npm not found; install tree-sitter-cli 0.25+ yourself"
        return
    fi
    info "Installing tree-sitter CLI with npm into $NPM_PREFIX"
    npm install -g --prefix "$NPM_PREFIX" tree-sitter-cli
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

list_components() {
    local entry name
    echo "Components:"
    for entry in "${COMPONENTS[@]}"; do
        printf '  %-12s %s\n' "${entry%%:*}" "${entry#*:}"
    done
    echo
    echo "Groups:"
    for name in all links terminal desktop; do
        printf '  %-12s %s\n' "$name" "${ALIASES[$name]}"
    done
    echo "  (links only links configs: no apt, npm, Neovim, kitty or font installs)"
}

is_component() {
    local entry
    for entry in "${COMPONENTS[@]}"; do
        [ "${entry%%:*}" = "$1" ] && return 0
    done
    return 1
}

# --- parse arguments ---------------------------------------------------------------------

[ $# -eq 0 ] && set -- all
declare -A SELECTED=()
LINKS_ONLY=1 # stays set only if every argument is "links"
for arg in "$@"; do
    case $arg in
        -h | --help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; echo; list_components; exit 0 ;;
        -l | --list) list_components; exit 0 ;;
        --links-only) arg=links ;; # old spelling
    esac
    [ "$arg" = links ] || LINKS_ONLY=
    if [ -n "${ALIASES[$arg]:-}" ]; then
        for name in ${ALIASES[$arg]}; do SELECTED[$name]=1; done
    elif is_component "$arg"; then
        SELECTED[$arg]=1
    else
        echo "unknown component: $arg (see --list)" >&2
        exit 1
    fi
done

# --- run ---------------------------------------------------------------------------------

if [ -z "$LINKS_ONLY" ]; then
    declare -A want=()
    for name in "${!SELECTED[@]}"; do
        for pkg in ${APT_DEPS[$name]:-}; do want[$pkg]=1; done
    done
    mapfile -t pkgs < <(printf '%s\n' "${!want[@]}" | sed '/^$/d' | sort)
    install_apt ${pkgs[@]+"${pkgs[@]}"}
fi

for entry in "${COMPONENTS[@]}"; do
    name=${entry%%:*}
    [ -n "${SELECTED[$name]:-}" ] || continue
    case $name in
        packages) ;; # apt only, done above
        nvim)
            if [ -z "$LINKS_ONLY" ]; then
                install_neovim
                install_npm # Mason installs pyright with npm; markdown-preview builds with it
                install_tree_sitter
            fi
            install_config nvim
            ;;
        kitty)
            if [ -z "$LINKS_ONLY" ]; then
                install_kitty
                [ -n "${SELECTED[font]:-}" ] || install_font
            fi
            install_config kitty
            ;;
        font) install_font ;;
        *) install_config "$name" ;;
    esac
done

if [ -n "$BACKED_UP" ]; then
    info "Replaced files were moved to $BACKUP"
fi
if [ -n "${SELECTED[nvim]:-}" ]; then
    info "Done. Open a new shell; Neovim installs its plugins (pinned in nvim/nvim-pack-lock.json)" \
        "and Mason its LSPs on first launch."
else
    info "Done."
fi
