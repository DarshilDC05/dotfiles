vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking text',
  group = vim.api.nvim_create_augroup('config-highlight-yank', { clear = true }),
  callback = function() vim.hl.on_yank() end,
})

-- 'autoread' only reloads when nvim checks the file, so check on these events.
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold', 'CursorHoldI' }, {
  desc = 'Reload files changed outside nvim',
  group = vim.api.nvim_create_augroup('config-autoread', { clear = true }),
  command = 'checktime',
})
