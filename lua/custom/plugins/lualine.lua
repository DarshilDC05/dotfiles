-- Statusline. Replaces kickstart's `mini.statusline` (see SECTION 3 of
-- init.lua, where its setup call is deliberately left out).
--
-- Ported from a lazy.nvim config. The upstream version had a section showing
-- lazy.nvim's pending-update count via `require('lazy.status')`; that is
-- specific to that plugin manager and has no `vim.pack` equivalent, so it is
-- dropped rather than faked.

local gh = function(repo) return 'https://github.com/' .. repo end

vim.pack.add { gh 'nvim-lualine/lualine.nvim' }

local lualine = require 'lualine'

lualine.setup {
  options = {
    -- Follow whatever colorscheme is active, so the statusline restyles
    -- itself along with the rest of the UI when you use the theme picker.
    theme = 'auto',
    icons_enabled = vim.g.have_nerd_font,
  },
  sections = {
    lualine_b = {
      { 'branch' },
      { 'diagnostics' },
    },
    lualine_x = {
      { 'encoding' },
      { 'fileformat' },
      { 'filetype' },
    },
  },
}

-- `theme = 'auto'` is resolved once at setup, so a later `:colorscheme` needs
-- an explicit refresh for the statusline to pick up the new palette.
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('custom-lualine-theme-sync', { clear = true }),
  callback = function() pcall(lualine.refresh) end,
})
