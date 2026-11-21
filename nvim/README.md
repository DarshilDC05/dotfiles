# My Neovim config

Personal Neovim configuration. Started from [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim)
and since split into modules. Requires Neovim **0.12+** (uses the built-in `vim.pack` plugin manager).

Lives in the `nvim/` folder of my [dotfiles](../README.md); `install.sh` there links it to
`~/.config/nvim` and installs Neovim and the tools it needs. Plugins install automatically on
first launch at the versions pinned in `nvim-pack-lock.json`.

## Layout

| File | What |
|---|---|
| `init.lua` | Leader key, then loads everything below in order |
| `lua/config/options.lua` | Editor options and diagnostics display |
| `lua/config/keymaps.lua` | Keymaps that don't need a plugin (windows, terminal split) |
| `lua/config/autocmds.lua` | Yank highlight, reload files changed on disk |
| `lua/config/pack.lua` | `gh()` URL helper and post-install build steps |
| `lua/plugins/ui.lua` | which-key, devicons, fidget |
| `lua/plugins/editing.lua` | guess-indent, autopairs, todo-comments, mini.ai/surround |
| `lua/plugins/git.lua` | gitsigns (hunks, `<leader>h…`), diffview (diffs and history, `<leader>g…`) |
| `lua/plugins/telescope.lua` | Fuzzy finder and its `<leader>s…` keys, LSP pickers |
| `lua/plugins/neo-tree.lua` | File tree (`<leader>e`) |
| `lua/plugins/lsp.lua` | Language servers (Mason installs them) and LSP keys |
| `lua/plugins/format.lua` | conform.nvim (`<leader>f`, optional format on save) |
| `lua/plugins/completion.lua` | blink.cmp and LuaSnip |
| `lua/plugins/treesitter.lua` | Parsers, highlighting, indentation |
| `lua/plugins/markdown.lua` | Markdown rendered in the buffer (`<leader>tm` toggles), inline images, `:MarkdownPreview` in the browser |
| `lua/plugins/cmake.lua` | CMake projects: configure/build/run/debug (`<leader>c…`), clangd reload |
| `lua/plugins/debug.lua` | nvim-dap: GDB for C/C++/Rust, debugpy for Python (`<leader>d…`) |
| `lua/plugins/bufferline.lua`, `lualine.lua`, `satellite.lua` | Buffer tabs, statusline, scrollbar |
| `lua/plugins/theme.lua` | Theme picker (`<leader>uc`, `:Theme`): tokyonight, catppuccin, koda, sora |

## Finding keys

Press `<leader>` (space) and wait: a menu lists every group (`d` debug, `g` git diffs, `h` git
hunks, `c` CMake, `s` search, ...). `<leader>D` and `<leader>H` open the debug and hunk menus in
sticky mode: they stay open so each action is a single key (`s` step, `j` next hunk, ...) until
`Esc`. `<leader>sk` searches all keymaps.

## Common tasks

- **Add a plugin:** `vim.pack.add { gh 'owner/repo' }` plus its `setup()` in the matching
  `lua/plugins/` file (or a new file, required from `init.lua`).
- **Remove a plugin:** delete its lines, then `:lua vim.pack.del { 'repo-name' }`.
- **Update plugins:** `:lua vim.pack.update()`, then `:w` in the review buffer to apply.
- **Add a language server:** add it to `servers` in `lua/plugins/lsp.lua`.
- **Add a theme:** add an entry to `registry` in `lua/plugins/theme.lua`.

The `upstream` git remote still points at kickstart.nvim for reference, but this config no longer
follows its single-file layout, so merging upstream changes won't apply cleanly.

## Images in markdown

Linked images (`![alt](path.png)`) are drawn inline by snacks.nvim through kitty's graphics
protocol, so they only show in kitty (or another terminal that speaks that protocol). Inside tmux they need
`set -g allow-passthrough on`, which `tmux/tmux.conf` sets; images can still flicker or linger
when switching tmux panes. `:checkhealth snacks` shows what's missing.

## C++ projects

`cpp-new myproj` (from `~/dotfiles/bin`) creates a CMake + Ninja project: every `.cpp` in `src/` is
built automatically, and `./run [args]` builds if needed and runs `build/debug/myproj`. In nvim,
opened from the project root: `<leader>cg` configure once, then `<leader>cb` build,
`<leader>cr` run, `<leader>cd` debug (breakpoints with `<leader>db`).
