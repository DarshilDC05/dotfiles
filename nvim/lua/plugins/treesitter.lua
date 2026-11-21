-- Syntax highlighting and indentation from treesitter parsers. Parsers for
-- other languages are installed automatically the first time you open one.
local ts_plugin = { src = require('config.pack').gh 'nvim-treesitter/nvim-treesitter', version = 'main' }
vim.pack.add { ts_plugin }

local ts = require 'nvim-treesitter'
ts.install { 'bash', 'c', 'diff', 'html', 'lua', 'luadoc', 'markdown', 'markdown_inline', 'query', 'vim', 'vimdoc' }

local function attach(buf, language)
  if not vim.treesitter.language.add(language) then return end
  vim.treesitter.start(buf, language)

  -- Treesitter folds, if wanted:
  -- vim.wo.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
  -- vim.wo.foldmethod = 'expr'

  if vim.treesitter.query.get(language, 'indents') then vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" end
end

local available = ts.get_available()

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('config-treesitter', { clear = true }),
  callback = function(args)
    local language = vim.treesitter.language.get_lang(args.match)
    if not language then return end

    if vim.tbl_contains(ts.get_installed 'parsers', language) then
      attach(args.buf, language)
    elseif vim.tbl_contains(available, language) then
      ts.install(language):await(function() attach(args.buf, language) end)
    else
      attach(args.buf, language) -- parser may exist outside nvim-treesitter
    end
  end,
})
