-- Indentation: 4 spaces.
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.expandtab = true
vim.o.autoindent = true
vim.o.smartindent = true
-- Language-specific indentation comes from Neovim's indent files (C files get
-- cindent from there) or from treesitter (plugins/treesitter.lua).

-- Hybrid line numbers: absolute on the cursor line, relative elsewhere.
vim.o.number = true
vim.o.relativenumber = true

vim.o.mouse = 'a'
vim.o.showmode = false -- lualine shows the mode
vim.o.breakindent = true
vim.o.undofile = true
vim.o.ignorecase = true -- case-insensitive search...
vim.o.smartcase = true -- ...unless the pattern has a capital
vim.o.signcolumn = 'yes'
vim.o.updatetime = 250 -- also drives CursorHold (LSP highlight, autoread check)
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.o.inccommand = 'split' -- live preview of :s
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.confirm = true -- ask to save instead of failing on :q
vim.o.autoread = true -- reload files changed outside nvim (see config/autocmds.lua)

-- System clipboard. Deferred because it can slow startup.
vim.schedule(function() vim.o.clipboard = 'unnamedplus' end)

vim.diagnostic.config {
  update_in_insert = false,
  severity_sort = true,
  float = { border = 'rounded', source = 'if_many' },
  underline = { severity = { min = vim.diagnostic.severity.WARN } },
  virtual_text = true,
  virtual_lines = false,
  -- Open the float when jumping with [d / ]d.
  jump = {
    on_jump = function(_, bufnr) vim.diagnostic.open_float { bufnr = bufnr, scope = 'cursor', focus = false } end,
  },
}
