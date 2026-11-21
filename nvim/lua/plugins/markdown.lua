-- Markdown: rendered in the buffer, images inline, and a browser preview.
local gh = require('config.pack').gh

vim.pack.add {
  gh 'MeanderingProgrammer/render-markdown.nvim',
  gh 'folke/snacks.nvim',
  gh 'iamcco/markdown-preview.nvim',
}

-- Renders headings, code blocks, tables, checkboxes and quotes in place, using
-- the treesitter parsers. The cursor line shows raw markdown for editing.
-- :RenderMarkdown toggle switches it off and on.
require('render-markdown').setup {}
vim.keymap.set('n', '<leader>tm', '<cmd>RenderMarkdown toggle<CR>', { desc = '[T]oggle [M]arkdown rendering' })

-- Only the image module of snacks.nvim; its other modules stay off unless enabled.
-- Draws linked images (and LaTeX math) inline below the link via kitty's
-- graphics protocol. Needs ImageMagick (`magick` or `convert`) for non-PNG
-- formats. Inside tmux it needs `allow-passthrough on` (tmux/tmux.conf).
-- Problems: :checkhealth snacks
require('snacks').setup {
  image = { enabled = true },
}

-- :MarkdownPreview opens a live preview in the browser (Mermaid, math, the
-- full page). Its app/ needs `npm install`, which config/pack.lua runs after
-- install and update.
