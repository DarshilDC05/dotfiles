-- Git change markers in the sign column, plus hunk keys under <leader>h.
vim.pack.add { require('config.pack').gh 'lewis6991/gitsigns.nvim' }
require('gitsigns').setup {
  signs = {
    add = { text = '+' }, ---@diagnostic disable-line: missing-fields
    change = { text = '~' }, ---@diagnostic disable-line: missing-fields
    delete = { text = '_' }, ---@diagnostic disable-line: missing-fields
    topdelete = { text = '‾' }, ---@diagnostic disable-line: missing-fields
    changedelete = { text = '~' }, ---@diagnostic disable-line: missing-fields
  },

  on_attach = function(bufnr)
    local gs = require 'gitsigns'
    local function map(mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc }) end

    -- ]c / [c jump between hunks (and keep their built-in meaning in diff mode).
    map('n', ']c', function()
      if vim.wo.diff then return vim.cmd.normal { ']c', bang = true } end
      gs.nav_hunk 'next'
    end, 'Jump to next git [c]hange')
    map('n', '[c', function()
      if vim.wo.diff then return vim.cmd.normal { '[c', bang = true } end
      gs.nav_hunk 'prev'
    end, 'Jump to previous git [c]hange')
    -- Same jumps inside the <leader>h menu, so the sticky menu (<leader>H) can
    -- walk through hunks with j/k and stage (s) or reset (r) each one.
    map('n', '<leader>hj', function() gs.nav_hunk 'next' end, 'next hunk')
    map('n', '<leader>hk', function() gs.nav_hunk 'prev' end, 'previous hunk')
    map('n', '<leader>H', function() require('which-key').show { keys = '<leader>h', loop = true } end, 'Git hunk mode (sticky menu)')

    map('v', '<leader>hs', function() gs.stage_hunk { vim.fn.line '.', vim.fn.line 'v' } end, 'git [s]tage hunk')
    map('v', '<leader>hr', function() gs.reset_hunk { vim.fn.line '.', vim.fn.line 'v' } end, 'git [r]eset hunk')
    map('n', '<leader>hs', gs.stage_hunk, 'git [s]tage hunk')
    map('n', '<leader>hr', gs.reset_hunk, 'git [r]eset hunk')
    map('n', '<leader>hS', gs.stage_buffer, 'git [S]tage buffer')
    map('n', '<leader>hR', gs.reset_buffer, 'git [R]eset buffer')
    map('n', '<leader>hp', gs.preview_hunk, 'git [p]review hunk')
    map('n', '<leader>hi', gs.preview_hunk_inline, 'git preview hunk [i]nline')
    map('n', '<leader>hb', function() gs.blame_line { full = true } end, 'git [b]lame line')
    map('n', '<leader>hd', gs.diffthis, 'git [d]iff against index')
    map('n', '<leader>hD', function() gs.diffthis '@' end, 'git [D]iff against last commit')
    map('n', '<leader>hq', gs.setqflist, 'git hunk [q]uickfix list (this file)')
    map('n', '<leader>hQ', function() gs.setqflist 'all' end, 'git hunk [Q]uickfix list (whole repo)')

    map('n', '<leader>tb', gs.toggle_current_line_blame, '[T]oggle git [b]lame line')
    map('n', '<leader>tw', gs.toggle_word_diff, '[T]oggle git [w]ord diff')

    -- `ih` text object: vih selects the hunk, dih deletes it.
    map({ 'o', 'x' }, 'ih', gs.select_hunk, 'git hunk')
  end,
}

-- Side-by-side diff of all changed files, and file/branch history.
-- In the view: <Tab>/<S-Tab> next/previous file, - stage/unstage, g? help.
vim.pack.add { require('config.pack').gh 'sindrets/diffview.nvim' }
require('diffview').setup {}

local function map(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { desc = desc }) end
map('<leader>gd', '<cmd>DiffviewOpen<CR>', '[G]it [D]iff working tree')
map('<leader>gm', '<cmd>DiffviewOpen origin/HEAD...HEAD<CR>', '[G]it diff against [M]ain (this branch)')
map('<leader>gf', '<cmd>DiffviewFileHistory %<CR>', '[G]it [F]ile history')
map('<leader>gl', '<cmd>DiffviewFileHistory<CR>', '[G]it [L]og (repo history)')
map('<leader>gq', '<cmd>DiffviewClose<CR>', '[G]it diff [Q]uit')
pcall(function() require('which-key').add { { '<leader>g', group = '[G]it' } } end)
