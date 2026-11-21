-- Keymaps that need no plugins. Plugin keymaps live with their plugin.
local map = vim.keymap.set

map('n', '<Esc>', '<cmd>nohlsearch<CR>')
map('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })
map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

map('n', '<leader>tt', function()
  vim.cmd 'belowright split'
  vim.cmd 'resize 12'
  vim.cmd 'terminal'
end, { desc = '[T]oggle: open [T]erminal split' })

-- Window focus.
map('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
map('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
map('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
map('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })

-- Window resize (dragging the separator with the mouse also works).
map('n', '<C-Up>', '<Cmd>resize +2<CR>', { desc = 'Increase window height' })
map('n', '<C-Down>', '<Cmd>resize -2<CR>', { desc = 'Decrease window height' })
map('n', '<C-Left>', '<Cmd>vertical resize -4<CR>', { desc = 'Decrease window width' })
map('n', '<C-Right>', '<Cmd>vertical resize +4<CR>', { desc = 'Increase window width' })
