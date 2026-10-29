# dotfiles

My dotfiles. Each config lives in this repo and is symlinked into place, so editing either side
edits the same file.

## Setup on a new machine

```sh
git clone https://github.com/DarshilDC05/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` (Debian/Ubuntu; asks for sudo for apt):

1. Installs CLI tools with apt: git, curl, ripgrep, fd, fzf, jq, xclip, wl-clipboard,
   tree-sitter-cli, tmux, zoxide, btop, and build tools for Neovim plugins.
2. Installs the latest Neovim to `~/.local/nvim-linux-<arch>` if Neovim 0.12+ is missing.
3. Installs kitty to `~/.local/kitty.app` with desktop integration, if missing.
4. Installs JetBrainsMono Nerd Font to `~/.local/share/fonts`, if missing.
5. Symlinks every config below into place. Anything it would replace is moved to
   `~/.dotfiles-backup/<timestamp>/` first.

It is safe to re-run. `./install.sh --links-only` only does step 5.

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
| `bin/*` | `~/.local/bin/*` | desktop helper scripts (bar mode, snipping tool, idle sync, ...) |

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
