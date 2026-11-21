local gh = require('config.pack').gh

-- Snippet engine. jsregexp is built after install (see config/pack.lua).
vim.pack.add { { src = gh 'L3MON4D3/LuaSnip', version = vim.version.range '2.*' } }
require('luasnip').setup {}

-- Completion menu.
-- super-tab preset: <Tab> accepts, <C-n>/<C-p> or arrows select, <C-space>
-- opens the menu or docs, <C-e> hides it, <C-k> toggles signature help.
vim.pack.add { { src = gh 'saghen/blink.cmp', version = vim.version.range '1.*' } }
require('blink.cmp').setup {
  keymap = { preset = 'super-tab' },
  appearance = { nerd_font_variant = 'mono' },
  completion = {
    documentation = { auto_show = false, auto_show_delay_ms = 500 },
  },
  sources = { default = { 'lsp', 'path', 'snippets' } },
  snippets = { preset = 'luasnip' },
  -- Pure-Lua matcher; 'prefer_rust_with_warning' downloads a faster binary.
  fuzzy = { implementation = 'lua' },
  signature = { enabled = true },
}
