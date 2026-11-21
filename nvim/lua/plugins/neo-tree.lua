-- File tree on the left, <leader>e.
local gh = require('config.pack').gh
vim.pack.add { gh 'nvim-neo-tree/neo-tree.nvim', gh 'MunifTanjim/nui.nvim' }

-- neo-tree resets to its configured width every time it reopens, which throws
-- away a mouse resize. `window.width` may be a function that neo-tree calls on
-- each open, so return the last width we saw.
local width = 30

require('neo-tree').setup {
  window = { width = function() return width end },
}

local function remember_width(win)
  if
    win
    and vim.api.nvim_win_is_valid(win)
    and vim.api.nvim_win_get_config(win).relative == '' -- skip neo-tree's float mode
    and vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'neo-tree'
  then
    width = vim.api.nvim_win_get_width(win)
  end
end

local group = vim.api.nvim_create_augroup('neo-tree-remember-width', { clear = true })

-- WinResized catches the drag but doesn't fire in every case, so WinLeave and
-- WinClosed back it up (both still see the dragged width).
vim.api.nvim_create_autocmd('WinResized', {
  group = group,
  callback = function()
    for _, win in ipairs(vim.v.event.windows or {}) do
      remember_width(win)
    end
  end,
})
vim.api.nvim_create_autocmd('WinLeave', { group = group, callback = function() remember_width(vim.api.nvim_get_current_win()) end })
vim.api.nvim_create_autocmd('WinClosed', { group = group, callback = function(args) remember_width(tonumber(args.match)) end })

vim.keymap.set('n', '<leader>e', '<cmd>Neotree filesystem reveal left<CR>', { desc = 'File Explorer' })
