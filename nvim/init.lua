-- Neovim config. Started from kickstart.nvim, now split into modules:
--   lua/config/   editor settings that need no plugins
--   lua/plugins/  one file per plugin or area, each with its own vim.pack.add
--
-- Plugins are managed by vim.pack (built in since Neovim 0.12):
--   :lua vim.pack.update()            update (review buffer: :w to apply, :q to cancel)
--   :lua vim.pack.del { 'name' }      uninstall
-- Versions are pinned in nvim-pack-lock.json.

vim.loader.enable()

-- Must be set before any plugin maps keys with <leader>.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.have_nerd_font = true

require 'config.options'
require 'config.keymaps'
require 'config.autocmds'
require 'config.pack'

require 'plugins.ui'
require 'plugins.editing'
require 'plugins.git'
require 'plugins.telescope'
require 'plugins.neo-tree'
require 'plugins.lsp'
require 'plugins.format'
require 'plugins.completion'
require 'plugins.treesitter'
require 'plugins.markdown'
require 'plugins.debug'
require 'plugins.cmake' -- after debug: uses its gdb adapter
require 'plugins.bufferline'
require 'plugins.lualine'
require 'plugins.satellite'
require 'plugins.theme' -- last: applies the saved colorscheme

-- vim: ts=2 sts=2 sw=2 et
