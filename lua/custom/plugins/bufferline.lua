-- Tabs for open buffers.
--
-- Ported from a lazy.nvim config to `vim.pack`: the plugin spec became a
-- `vim.pack.add` call, and the lazy `config = function() ... end` body is now
-- just top-level code in this file.

local gh = function(repo) return 'https://github.com/' .. repo end

vim.pack.add { gh 'akinsho/bufferline.nvim' }

local bufferline = require 'bufferline'

local function hl(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end

local function fg_or_nil(group)
  local value = hl(group)
  return value and value.fg or nil
end

-- The tabline background is not derived from the colorscheme by bufferline, so
-- we recompute it from the active theme's `TabLine*`/`Normal` groups. Without
-- this, switching colorschemes leaves a mismatched strip across the top.
local function sync_fill_highlight()
  local tabline_fill = hl 'TabLineFill'
  local tabline = hl 'TabLine'
  local normal = hl 'Normal'
  local fill_bg = (tabline_fill and tabline_fill.bg) or (tabline and tabline.bg) or (normal and normal.bg)

  if fill_bg then vim.api.nvim_set_hl(0, 'BufferLineFill', { bg = fill_bg }) end
end

local function sync_tab_highlights()
  local normal = hl 'Normal'
  local tabline = hl 'TabLine'
  local tabline_sel = hl 'TabLineSel'

  if not normal then return end

  local base_bg = (tabline and tabline.bg) or normal.bg
  local base_fg = (tabline and tabline.fg) or normal.fg
  local selected_bg = (tabline_sel and tabline_sel.bg) or normal.bg or base_bg
  local selected_fg = (tabline_sel and tabline_sel.fg) or normal.fg
  local warn = fg_or_nil 'DiagnosticWarn'

  local groups = {
    BufferLineBackground = { bg = base_bg, fg = base_fg },
    BufferLineBufferVisible = { bg = base_bg, fg = base_fg },
    BufferLineBufferSelected = { bg = selected_bg, fg = selected_fg, bold = true },
    BufferLineDuplicate = { bg = base_bg, fg = base_fg },
    BufferLineDuplicateVisible = { bg = base_bg, fg = base_fg },
    BufferLineDuplicateSelected = { bg = selected_bg, fg = selected_fg, bold = true },
    BufferLineModified = { bg = base_bg, fg = warn or base_fg },
    BufferLineModifiedVisible = { bg = base_bg, fg = warn or base_fg },
    BufferLineModifiedSelected = { bg = selected_bg, fg = warn or selected_fg },
    BufferLineSeparator = { bg = base_bg, fg = base_bg },
    BufferLineSeparatorVisible = { bg = base_bg, fg = base_bg },
    BufferLineSeparatorSelected = { bg = selected_bg, fg = selected_bg },
    BufferLineIndicatorSelected = { bg = selected_bg, fg = fg_or_nil 'Special' or selected_fg },
  }

  for group, value in pairs(groups) do
    vim.api.nvim_set_hl(0, group, value)
  end
end

local options = {
  options = {
    mode = 'buffers',
    separator_style = 'thin',
    always_show_bufferline = true,
    sort_by = 'insert_after_current',
    diagnostics = false,
    -- Icons need a Nerd Font; `nvim-web-devicons` is only installed when
    -- `vim.g.have_nerd_font` is true (see SECTION 3 of init.lua).
    show_buffer_icons = vim.g.have_nerd_font,
    modified_icon = vim.g.have_nerd_font and '●' or '+',
    show_buffer_close_icons = false,
    show_close_icon = false,
  },
}

local function apply()
  bufferline.setup(options)
  sync_fill_highlight()
  sync_tab_highlights()
end

apply()

vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('custom-bufferline-theme-sync', { clear = true }),
  callback = apply,
})

-- [[ Keymaps ]]
-- `[`/`]` pairs are used instead of the upstream config's `<leader>h`/`<leader>l`,
-- which collide with the `[H]unk` which-key group in init.lua.
local map = function(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { silent = true, desc = desc }) end

map(']b', '<Cmd>BufferLineCycleNext<CR>', 'Next buffer')
map('[b', '<Cmd>BufferLineCyclePrev<CR>', 'Previous buffer')
map(']B', '<Cmd>BufferLineMoveNext<CR>', 'Move buffer right')
map('[B', '<Cmd>BufferLineMovePrev<CR>', 'Move buffer left')
map('<leader>bb', '<Cmd>BufferLinePick<CR>', '[B]uffer pick')
map('<leader>bd', '<Cmd>bdelete<CR>', '[B]uffer [D]elete')
map('<leader>bo', '<Cmd>BufferLineCloseOthers<CR>', '[B]uffer close [O]thers')
map('<leader>bp', '<Cmd>BufferLineTogglePin<CR>', '[B]uffer [P]in')

-- Jump straight to a visible buffer by ordinal position.
for i = 1, 9 do
  map('<leader>' .. i, function() bufferline.go_to(i, true) end, 'Go to buffer ' .. i)
end

pcall(function() require('which-key').add { { '<leader>b', group = '[B]uffer' } } end)
