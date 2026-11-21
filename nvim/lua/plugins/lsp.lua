-- Language servers. Add a server to `servers` and Mason installs it on the
-- next start. :Mason shows what's installed.
local gh = require('config.pack').gh

---@type table<string, vim.lsp.Config>
local servers = {
  clangd = {},
  pyright = {},
  stylua = {}, -- Lua formatter

  lua_ls = {
    on_init = function(client)
      client.server_capabilities.documentFormattingProvider = false -- stylua formats Lua

      -- Projects with their own .luarc.json configure themselves. Otherwise
      -- assume Neovim Lua and give lua_ls the runtime as its library.
      if client.workspace_folders then
        local path = client.workspace_folders[1].name
        if path ~= vim.fn.stdpath 'config' and (vim.uv.fs_stat(path .. '/.luarc.json') or vim.uv.fs_stat(path .. '/.luarc.jsonc')) then return end
      end

      client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua, {
        runtime = { version = 'LuaJIT', path = { 'lua/?.lua', 'lua/?/init.lua' } },
        workspace = {
          checkThirdParty = false,
          library = vim.tbl_extend('force', vim.api.nvim_get_runtime_file('', true), {
            '${3rd}/luv/library',
            '${3rd}/busted/library',
          }),
        },
      })
    end,
    ---@type lspconfig.settings.lua_ls
    settings = { Lua = { format = { enable = false } } },
  },
}

-- Extra Mason tools that aren't LSP servers (formatters, linters, debug adapters).
local extra_tools = {
  'debugpy', -- Python debugger (plugins/debug.lua)
}

vim.pack.add {
  gh 'neovim/nvim-lspconfig', -- default server configs
  gh 'mason-org/mason.nvim', -- installs servers and tools
  gh 'mason-org/mason-lspconfig.nvim', -- maps lspconfig names to Mason package names
  gh 'WhoIsSethDaniel/mason-tool-installer.nvim', -- installs the list below
}
require('mason').setup {}
require('mason-tool-installer').setup { ensure_installed = vim.list_extend(vim.tbl_keys(servers), extra_tools) }

for name, server in pairs(servers) do
  vim.lsp.config(name, server)
  vim.lsp.enable(name)
end

-- Neovim's own LSP defaults (grn rename, gra code action, K hover, ...) plus the
-- extras below. Telescope pickers (grr, grd, ...) are in plugins/telescope.lua.
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('config-lsp-attach', { clear = true }),
  callback = function(event)
    local function map(keys, func, desc, mode) vim.keymap.set(mode or 'n', keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc }) end

    map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
    map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
    map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration') -- e.g. the C header

    local client = vim.lsp.get_client_by_id(event.data.client_id)

    -- Highlight other uses of the symbol under the cursor after a pause.
    if client and client:supports_method('textDocument/documentHighlight', event.buf) then
      local group = vim.api.nvim_create_augroup('config-lsp-highlight', { clear = false })
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, { buffer = event.buf, group = group, callback = vim.lsp.buf.document_highlight })
      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, { buffer = event.buf, group = group, callback = vim.lsp.buf.clear_references })
      vim.api.nvim_create_autocmd('LspDetach', {
        group = vim.api.nvim_create_augroup('config-lsp-detach', { clear = true }),
        callback = function(event2)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds { group = 'config-lsp-highlight', buffer = event2.buf }
        end,
      })
    end

    if client and client:supports_method('textDocument/inlayHint', event.buf) then
      map('<leader>th', function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }) end, '[T]oggle Inlay [H]ints')
    end
  end,
})
