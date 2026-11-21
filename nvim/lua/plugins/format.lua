-- Formatting with <leader>f. Uses a formatter from `formatters_by_ft` if one
-- is set, otherwise the LSP server's formatter.
vim.pack.add { require('config.pack').gh 'stevearc/conform.nvim' }

-- Filetypes to format on save, e.g. { lua = true, python = true }.
local format_on_save = {}

require('conform').setup {
  notify_on_error = false,
  format_on_save = function(bufnr)
    if format_on_save[vim.bo[bufnr].filetype] then return { timeout_ms = 500 } end
  end,
  default_format_opts = { lsp_format = 'fallback' },
  formatters_by_ft = {
    -- python = { 'isort', 'black' },
  },
}

vim.keymap.set({ 'n', 'v' }, '<leader>f', function() require('conform').format { async = true } end, { desc = '[F]ormat buffer' })
