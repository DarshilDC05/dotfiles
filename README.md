# dotfiles

My dotfiles. Each config lives in this repo and is symlinked into place, so editing either side
edits the same file.

## Setup on a new machine

```sh
git clone https://github.com/DarshilDC05/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` (Debian/Ubuntu; asks for sudo for apt) is split into components. With no
arguments it installs all of them; otherwise only the ones named:

```sh
./install.sh                 # everything
./install.sh nvim tmux bash  # just these, with their dependencies
./install.sh links           # only (re)create the symlinks, install nothing
./install.sh --list          # show components and groups
```

| Component | Installs | Links |
| :-- | :-- | :-- |
| `packages` | git, curl, jq, ripgrep, fd, fzf, xclip, wl-clipboard, zoxide, tmux, btop | |
| `nvim` | Neovim 0.12+ (latest release to `~/.local/nvim-linux-<arch>`, if missing); nodejs/npm, gcc, make, unzip, ripgrep, fd, clipboard tools, gdb, python3-venv, imagemagick, g++/cmake/ninja; tree-sitter CLI from npm | `nvim/` |
| `kitty` | kitty to `~/.local/kitty.app` with desktop integration, JetBrainsMono Nerd Font (if missing) | `kitty.conf` |
| `font` | JetBrainsMono Nerd Font to `~/.local/share/fonts` | |
| `tmux`, `git`, `vim`, `nano`, `btop`, `qutebrowser` | that program from apt | its config |
| `bash` | fzf, zoxide; creates an empty `~/.bashrc.local` | bash files |
| `waybar`, `caelestia`, `quickshell`, `bin` | nothing (see "Not tracked") | desktop configs and scripts |

Groups: `all`, `links`, `terminal` (packages nvim kitty tmux bash git) and `desktop` (waybar
caelestia quickshell bin). Components run in a fixed order whatever order they're given in, and
their apt packages are installed in one go. Anything a link would replace is moved to
`~/.dotfiles-backup/<timestamp>/` first, and it is safe to re-run (installed programs are skipped).

Neovim installs its plugins on first launch, at the versions pinned in `nvim/nvim-pack-lock.json`.

## What's here

| Repo path | Linked to | |
| :-- | :-- | :-- |
| `nvim/` | `~/.config/nvim` | Neovim config, based on kickstart.nvim ([details](nvim/README.md)) |
| `kitty/kitty.conf` | `~/.config/kitty/kitty.conf` | kitty terminal |
| `tmux/` | `~/.config/tmux` | tmux, with the [sora](https://github.com/Aejkatappaja/sora) theme matching Neovim |
| `bash/bashrc`, `bash_profile`, `profile` | `~/.bashrc`, `~/.bash_profile`, `~/.profile` | shell |
| `git/gitconfig`, `git/ignore` | `~/.gitconfig`, `~/.config/git/ignore` | git identity and global ignores |
| `vim/vimrc` | `~/.vimrc` | plain Vim, colours matching kitty |
| `nano/nanorc` | `~/.nanorc` | |
| `btop/btop.conf` | `~/.config/btop/btop.conf` | |
| `qutebrowser/config.py` | `~/.config/qutebrowser/config.py` | |
| `waybar/` | `~/.config/waybar/*` | top bar for the Hyprland desktop |
| `caelestia/` | `~/.config/caelestia/*` | Caelestia (Hyprland shell) user overrides and templates |
| `quickshell/overview/` | `~/.config/quickshell/overview` | Super+Tab overview and Alt+Tab switcher |
| `bin/*` | `~/.local/bin/*` | helper scripts: `cpp-new` (new CMake C++ project), desktop scripts (bar mode, snipping tool, idle sync, ...) |

`caelestia/shell.json` is copied rather than linked, and only when missing: `bar-mode` and
`idle-sync` rewrite it on every change.

## Not tracked

- **Secrets and machine-specific shell settings** go in `~/.bashrc.local`, which `.bashrc` sources
  last. `install.sh` creates an empty one.
- **The Hyprland/Caelestia desktop itself.** The `caelestia/`, `waybar/`, `quickshell/` and `bin/`
  configs only do something once [Caelestia](https://github.com/caelestia-dots/caelestia),
  Quickshell and Hyprland are installed. `~/.config/hypr` is a symlink into that repo's clone.
- **Generated theme files** (btop, fuzzel, htop, cava, gtk, zed themes): Caelestia writes these
  from the current colour scheme.
- Several Caelestia configs use absolute `/home/yoga/...` paths, so they assume the same username.
