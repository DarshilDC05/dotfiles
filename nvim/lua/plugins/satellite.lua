-- Scrollbar on the right edge of the window, with marks for search hits,
-- diagnostics, git changes and marks.

vim.pack.add { require('config.pack').gh 'lewis6991/satellite.nvim' }

require('satellite').setup {}
