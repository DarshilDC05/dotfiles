local gh = require('config.pack').gh

-- Detect tabs vs spaces from the file's contents.
vim.pack.add { gh 'NMAC427/guess-indent.nvim' }
require('guess-indent').setup {}

vim.pack.add { gh 'windwp/nvim-autopairs' }
require('nvim-autopairs').setup {}

-- Highlight TODO:, FIX:, NOTE: and similar in comments.
vim.pack.add { gh 'folke/todo-comments.nvim' }
require('todo-comments').setup { signs = false }

-- Only mini.ai and mini.surround are used. The statusline is lualine, so
-- mini.statusline is deliberately not set up.
vim.pack.add { gh 'nvim-mini/mini.nvim' }

-- Better a/i text objects, e.g. va) yiiq ci'
require('mini.ai').setup {
  -- Avoid clashing with the built-in treesitter incremental selection (Neovim 0.12+).
  mappings = { around_next = 'aa', inside_next = 'ii' },
  n_lines = 500,
}

-- Surroundings: saiw) add, sd' delete, sr)' replace.
require('mini.surround').setup()

-- :MarkdownPreview opens a live preview in the browser. Its app/ folder is
-- installed with npm on first install (run `npm install` in app/ if missing).
vim.pack.add { gh 'iamcco/markdown-preview.nvim' }
