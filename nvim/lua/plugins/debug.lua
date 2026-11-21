-- Debugging for C / C++ / Rust (via GDB) and Python (via debugpy).
--
-- Ported from a lazy.nvim config, with the adapter swapped from `lldb-dap`
-- to GDB's own DAP interface: since GDB 14, `gdb --interpreter=dap` speaks the
-- Debug Adapter Protocol natively, so there is no adapter to install.
-- `lldb-dap` is registered too when present, and shows up as a second choice
-- in the configuration list when you start a session.

local gh = require('config.pack').gh

vim.pack.add {
  gh 'mfussenegger/nvim-dap',
  gh 'rcarriga/nvim-dap-ui',
  gh 'nvim-neotest/nvim-nio',
  gh 'theHamsta/nvim-dap-virtual-text',
  gh 'mfussenegger/nvim-dap-python',
}

local dap = require 'dap'
local uv = vim.uv or vim.loop

-- ---------------------------------------------------------------------------
-- Locating the binary to debug
-- ---------------------------------------------------------------------------

local function is_executable(path) return path and uv.fs_stat(path) ~= nil and vim.fn.executable(path) == 1 end

local function workspace_root()
  local current = vim.api.nvim_buf_get_name(0)
  local root = vim.fs.dirname(vim.fs.find({
    '.git',
    'compile_commands.json',
    'CMakeLists.txt',
    'Cargo.toml',
    'Makefile',
  }, {
    path = current ~= '' and current or vim.fn.getcwd(),
    upward = true,
  })[1] or '')

  return root ~= '' and root or vim.fn.getcwd()
end

-- Guess the executable from the current file's name, checking the usual build
-- output directories. Falls back to prompting when nothing matches.
local function pick_binary()
  local cwd = workspace_root()
  local stem = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':t:r')

  for _, candidate in ipairs {
    cwd .. '/' .. stem,
    cwd .. '/build/' .. stem,
    cwd .. '/bin/' .. stem,
    cwd .. '/build/debug/' .. stem,
    cwd .. '/build/Debug/' .. stem,
    cwd .. '/out/' .. stem,
  } do
    if is_executable(candidate) then
      vim.notify('DAP launching ' .. candidate, vim.log.levels.INFO)
      return candidate
    end
  end

  local picked = vim.fn.input('Path to executable: ', cwd .. '/', 'file')
  if picked == '' then
    vim.notify('DAP launch cancelled: no executable selected', vim.log.levels.WARN)
    return nil
  end
  if not is_executable(picked) then
    vim.notify('DAP launch aborted: not executable: ' .. picked, vim.log.levels.ERROR)
    return nil
  end

  return picked
end

local function prompt_args()
  local args = {}
  for arg in vim.fn.input('Program arguments: '):gmatch '%S+' do
    table.insert(args, arg)
  end
  return args
end

-- ---------------------------------------------------------------------------
-- Adapters
-- ---------------------------------------------------------------------------

local configurations = {}

local gdb = vim.fn.exepath 'gdb'
if gdb ~= '' then
  dap.adapters.gdb = {
    type = 'executable',
    command = gdb,
    args = { '--interpreter=dap', '--eval-command', 'set print pretty on' },
    -- Drop lldb-style fields that other plugins add (cmake-tools sends
    -- runInTerminal, console and initCommands). With runInTerminal or
    -- initCommands present, GDB runs the program without ever setting the
    -- breakpoints.
    enrich_config = function(config, on_config)
      local c = vim.deepcopy(config)
      c.runInTerminal, c.console, c.initCommands, c.stopOnEntry = nil, nil, nil, nil
      on_config(c)
    end,
  }

  vim.list_extend(configurations, {
    {
      name = 'Launch (gdb)',
      type = 'gdb',
      request = 'launch',
      program = pick_binary,
      cwd = '${workspaceFolder}',
      stopAtBeginningOfMainSubprogram = false,
    },
    {
      name = 'Launch with args (gdb)',
      type = 'gdb',
      request = 'launch',
      program = pick_binary,
      args = prompt_args,
      cwd = '${workspaceFolder}',
      stopAtBeginningOfMainSubprogram = false,
    },
    {
      name = 'Attach to process (gdb)',
      type = 'gdb',
      request = 'attach',
      pid = function() return require('dap.utils').pick_process() end,
      cwd = '${workspaceFolder}',
    },
  })
end

local lldb_dap = vim.fn.exepath 'lldb-dap'
local codelldb = vim.fn.exepath 'codelldb'

if lldb_dap ~= '' then
  dap.adapters.lldb = { type = 'executable', command = lldb_dap, name = 'lldb' }
elseif codelldb ~= '' then
  dap.adapters.lldb = {
    type = 'server',
    port = '${port}',
    executable = { command = codelldb, args = { '--port', '${port}' } },
  }
end

if dap.adapters.lldb then
  vim.list_extend(configurations, {
    {
      name = 'Launch (lldb)',
      type = 'lldb',
      request = 'launch',
      program = pick_binary,
      cwd = '${workspaceFolder}',
      stopOnEntry = false,
    },
    {
      name = 'Launch with args (lldb)',
      type = 'lldb',
      request = 'launch',
      program = pick_binary,
      args = prompt_args,
      cwd = '${workspaceFolder}',
      stopOnEntry = false,
    },
  })
end

if #configurations == 0 then
  vim.notify('No C/C++ debug adapter found. Install `gdb` (>= 14) or `lldb-dap`.', vim.log.levels.WARN)
end

dap.configurations.c = configurations
dap.configurations.cpp = configurations
dap.configurations.rust = configurations

-- ---------------------------------------------------------------------------
-- Python
-- ---------------------------------------------------------------------------
-- debugpy runs from Mason's own venv (installed via `extra_tools` in
-- plugins/lsp.lua). The program itself runs with the active $VIRTUAL_ENV or
-- $CONDA_PREFIX python, falling back to `python3`, which nvim-dap-python
-- resolves on its own. <leader>dc offers "file", "file:args", attach, etc.
local debugpy_python = vim.fn.stdpath 'data' .. '/mason/packages/debugpy/venv/bin/python'
if vim.fn.executable(debugpy_python) == 1 then
  require('dap-python').setup(debugpy_python)
else
  -- First start: Mason is still installing debugpy. Fall back to a python
  -- that has it, if any; restart nvim once Mason is done.
  require('dap-python').setup 'python3'
end

-- ---------------------------------------------------------------------------
-- UI
-- ---------------------------------------------------------------------------

local dapui = require 'dapui'

dapui.setup {
  layouts = {
    {
      elements = { 'scopes', 'breakpoints', 'stacks', 'watches' },
      size = 40,
      position = 'left',
    },
    {
      elements = { 'repl', 'console' },
      size = 10,
      position = 'bottom',
    },
  },
  controls = { enabled = false },
  -- Characters that render without a Nerd Font.
  icons = { expanded = '▾', collapsed = '▸', current_frame = '*' },
}

require('nvim-dap-virtual-text').setup {
  enabled = true,
  highlight_changed_variables = true,
  show_stop_reason = true,
}

dap.listeners.after.event_initialized['dapui_config'] = dapui.open
dap.listeners.before.event_terminated['dapui_config'] = dapui.close
dap.listeners.before.event_exited['dapui_config'] = dapui.close

-- Breakpoint signs, readable without a Nerd Font.
vim.fn.sign_define('DapBreakpoint', { text = '●', texthl = 'DiagnosticError', numhl = '' })
vim.fn.sign_define('DapBreakpointCondition', { text = '◆', texthl = 'DiagnosticWarn', numhl = '' })
vim.fn.sign_define('DapStopped', { text = '▶', texthl = 'DiagnosticInfo', linehl = 'Visual', numhl = '' })

-- ---------------------------------------------------------------------------
-- Keymaps
-- ---------------------------------------------------------------------------

local map = function(lhs, rhs, desc) vim.keymap.set('n', lhs, rhs, { desc = desc }) end

map('<leader>dc', dap.continue, 'Debug: [C]ontinue / launch')
map('<leader>db', dap.toggle_breakpoint, 'Debug: Toggle [B]reakpoint')
map('<leader>dB', function() dap.set_breakpoint(vim.fn.input 'Breakpoint condition: ') end, 'Debug: Conditional [B]reakpoint')
map('<leader>ds', dap.step_over, 'Debug: [S]tep over')
map('<leader>di', dap.step_into, 'Debug: Step [I]nto')
map('<leader>do', dap.step_out, 'Debug: Step [O]ut')
map('<leader>dr', dap.restart, 'Debug: [R]estart')
map('<leader>dt', dap.terminate, 'Debug: [T]erminate')
map('<leader>du', dapui.toggle, 'Debug: Toggle [U]I')

map('<leader>dw', function()
  local expr = vim.fn.input 'Watch expression: '
  if expr ~= '' then dapui.elements.watches.add(expr) end
end, 'Debug: Add [W]atch')
map('<leader>dW', function() dapui.elements.watches.remove() end, 'Debug: Remove [W]atch')
map('<leader>dC', function() dapui.elements.watches.clear() end, 'Debug: [C]lear watches')

-- Sticky debug menu: keeps the <leader>d list open so each step is one key
-- (s s i o c ...) instead of <leader>d + key every time. Esc closes it.
map('<leader>D', function() require('which-key').show { keys = '<leader>d', loop = true } end, 'Debug mode (sticky menu)')

pcall(function() require('which-key').add { { '<leader>d', group = '[D]ebug' } } end)
