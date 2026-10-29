-- Theme picker with persistence across restarts.
--
-- Ported from a lazy.nvim config. lazy.nvim could declare every colorscheme
-- with `lazy = true` and only clone it when needed; `vim.pack.add` always
-- clones eagerly, so instead each theme repo is installed the first time you
-- actually select one of its schemes. Startup stays at zero extra clones.

local M = {}

local gh = function(repo) return 'https://github.com/' .. repo end

-- Each entry maps one plugin to the scheme names it provides.
-- `config(scheme_name)` runs before `:colorscheme` for themes needing setup().
local registry = {
  -- Already installed by init.lua; listed here so they show up in the picker.
  { schemes = { 'ayu', 'ayu-dark', 'ayu-mirage', 'ayu-light' } },
  { schemes = { 'tokyonight', 'tokyonight-night', 'tokyonight-storm', 'tokyonight-moon', 'tokyonight-day' } },
  { schemes = { 'moonfly' } },
  { schemes = { 'nightfly' } },

  -- Installed on first use.
  { src = gh 'catppuccin/nvim', name = 'catppuccin', schemes = { 'catppuccin-mocha', 'catppuccin-macchiato', 'catppuccin-frappe', 'catppuccin-latte' },
  config = function()
    require("catppuccin").setup({
      flavour = "macchiato",
      color_overrides = {
        macchiato = {
          base   = "#000000", -- main editor background
          mantle = "#050505", -- sidebars / statusline
          crust  = "#000000", -- deepest background
        },
      },
    })
  end,
  },

  { src = gh 'rebelot/kanagawa.nvim', schemes = { 'kanagawa-wave', 'kanagawa-dragon', 'kanagawa-lotus' } },
  {
    src = gh 'oskarnurm/koda.nvim',
    schemes = { 'koda', 'koda-dark', 'koda-moss', 'koda-light', 'koda-glade' },
    -- koda takes its palette from setup(), so the variant must be configured
    -- before `:colorscheme`. These darkened backgrounds are what the reference
    -- config used; the light and glade variants take the theme's own defaults.
    config = function(scheme)
      local overrides = {
        ['koda-dark'] = { bg = '#090909', line = '#1a1a1a' },
        ['koda-moss'] = { bg = '#090d0e', line = '#151d1e' },
      }
      -- Bare `koda` follows 'background', matching its dark variant.
      if scheme == 'koda' and vim.o.background ~= 'light' then scheme = 'koda-dark' end
      require('koda').setup { colors = overrides[scheme] or {} }
    end,
  },
  { src = gh 'rose-pine/neovim', name = 'rose-pine', schemes = { 'rose-pine-main', 'rose-pine-moon', 'rose-pine-dawn' } },
  {
    src = gh 'Aejkatappaja/sora',
    schemes = { 'sora' },
    config = function()
      require('sora').setup {
        transparent = false, -- true lets the terminal background show through
        italic = true,
        italic_comments = true,

        -- Recolour the palette. Runs before any highlight group is built, so a
        -- change here reaches everything that uses that key -- setting `cyan`
        -- restyles functions, the accent and the terminal blue together.
        -- Mutate the table; a return value is ignored. Keys: see
        -- `lua/sora/palette.lua` in the plugin.
        on_colors = function(colors)
          colors.cyan = '#7dcfff'      -- the signature accent
          colors.fg_comment = '#6b7a90' -- comments, a touch brighter
          -- colors.bg = '#0b0d14'         -- darker background
          colors.bg = '#000000'         -- black background
          -- `bg` is the editor ground only. Floats and sidebars (neo-tree
          -- links NeoTreeNormal -> NormalFloat) read `bg_float`, and the
          -- statusline reads `bg_statusline`, so they have to follow it here
          -- or they keep sora's blue-tinted near-black and look untouched.
          colors.bg_float = '#000000'
          colors.bg_statusline = '#000000'
        end,

        -- Override individual highlight groups. Runs last, immediately before
        -- the groups are set, so it wins over everything above -- use it when
        -- one group is wrong rather than a whole colour.
        on_highlights = function(highlights, colors)
           highlights.Comment = { fg = colors.fg_dim, italic = false }
           highlights.CursorLine = { bg = '#141824' }
           highlights['@keyword'] = { fg = colors.rose, bold = true }
        end,
      }
    end,
  },
  { src = gh 'ellisonleao/gruvbox.nvim', schemes = { 'gruvbox' } },
  { src = gh 'EdenEast/nightfox.nvim', schemes = { 'nightfox', 'dayfox', 'dawnfox', 'duskfox', 'nordfox', 'terafox', 'carbonfox' } },
  { src = gh 'navarasu/onedark.nvim', schemes = { 'onedark' } },
  { src = gh 'sainnhe/everforest', schemes = { 'everforest' } },
  { src = gh 'sainnhe/sonokai', schemes = { 'sonokai' } },
  { src = gh 'Mofiqul/dracula.nvim', schemes = { 'dracula', 'dracula-soft' } },
  { src = gh 'shaunsingh/nord.nvim', schemes = { 'nord' } },
  { src = gh 'nyoom-engineering/oxocarbon.nvim', schemes = { 'oxocarbon' } },
  { src = gh 'projekt0n/github-nvim-theme', schemes = { 'github_dark_default', 'github_dark_dimmed', 'github_light_default' } },

  -- Ships with Neovim, nothing to install.
  { schemes = { 'default', 'habamax', 'retrobox', 'sorbet', 'vim', 'wildcharm', 'zaibatsu' } },
}

local config = {
  -- default = 'catppuccin-macchiato',
  default = 'sora',
  state_file = vim.fs.joinpath(vim.fn.stdpath 'state', 'theme.txt'),
}

local themes, owner = {}, {}
for _, entry in ipairs(registry) do
  for _, scheme in ipairs(entry.schemes) do
    table.insert(themes, scheme)
    owner[scheme] = entry
  end
end

local function persist(name)
  vim.fn.mkdir(vim.fs.dirname(config.state_file), 'p')
  vim.fn.writefile({ name }, config.state_file)
end

local function read_persisted()
  if vim.fn.filereadable(config.state_file) == 0 then return nil end
  return vim.fn.readfile(config.state_file)[1]
end

local function installed_names()
  local names = {}
  local ok, plugins = pcall(vim.pack.get)
  if not ok then return names end
  for _, plugin in ipairs(plugins) do
    names[plugin.spec.name] = true
  end
  return names
end

-- Make the owning plugin available, installing it on first use. Returns false
-- if that failed, so we don't try to apply a scheme that cannot load.
local function ensure_installed(entry)
  if not entry.src then return true end

  local name = entry.name or vim.fn.fnamemodify(entry.src, ':t'):gsub('%.git$', '')

  -- `vim.pack.add` must run even when the repo is already on disk, because it
  -- is what puts the plugin's `lua/` directory on the runtimepath. Skipping it
  -- looks fine -- `:colorscheme` searches 'packpath' on its own -- right up
  -- until a theme's `colors/*.lua` calls `require('<plugin>')` and fails.
  -- Re-adding an already installed plugin is offline and cheap.
  local first_use = not installed_names()[name]
  if first_use then vim.notify(('Installing %s...'):format(name), vim.log.levels.INFO) end

  local spec = { src = entry.src }
  if entry.name then spec.name = entry.name end

  local ok, err = pcall(vim.pack.add, { spec }, { confirm = false })
  if not ok then
    vim.notify(('Failed to %s %s: %s'):format(first_use and 'install' or 'load', name, err), vim.log.levels.ERROR)
    return false
  end

  return true
end

-- The variant we last applied. This is tracked separately from
-- `vim.g.colors_name` because several themes report a single shared name for
-- all their variants: picking `kanagawa-dragon` leaves `colors_name` set to
-- plain `kanagawa`, and `rose-pine-moon` leaves `rose-pine`. Relying on
-- `colors_name` alone would break cycling (the current variant is not findable
-- in the list, so it would restart from the default) and the picker's
-- "(current)" marker.
local current_name = nil
local applying = false

local function apply(name, opts)
  opts = opts or {}

  local entry = owner[name]
  if not entry then
    vim.notify(('Unknown theme: %s'):format(name), vim.log.levels.ERROR)
    return false
  end

  if not ensure_installed(entry) then return false end

  -- `config` receives the scheme name, since one plugin can supply several
  -- variants that need different setup (koda below).
  if entry.config then pcall(entry.config, name) end

  applying = true
  local ok, err = pcall(vim.cmd.colorscheme, name)
  applying = false

  if not ok then
    vim.notify(('Failed to load theme %s: %s'):format(name, err), vim.log.levels.ERROR)
    return false
  end

  current_name = name

  if opts.persist ~= false then persist(name) end
  if opts.notify then vim.notify(('Theme: %s'):format(name), vim.log.levels.INFO) end

  return true
end

-- Keep in step with a colorscheme set outside this module, e.g. a bare
-- `:colorscheme habamax`.
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('custom-theme-track-current', { clear = true }),
  callback = function()
    if not applying then current_name = vim.g.colors_name end
  end,
})

local function index_of(name)
  for i, theme in ipairs(themes) do
    if theme == name then return i end
  end
  return nil
end

function M.names() return vim.deepcopy(themes) end

function M.current() return current_name or vim.g.colors_name end

function M.set(name, opts) return apply(name, opts) end

function M.cycle(step)
  step = step or 1
  local current = index_of(M.current()) or index_of(config.default) or 1
  local next_index = ((current - 1 + step) % #themes) + 1
  return apply(themes[next_index], { notify = true })
end

function M.select()
  vim.ui.select(themes, {
    prompt = 'Select theme',
    format_item = function(item)
      if item == M.current() then return item .. ' (current)' end
      return item
    end,
  }, function(choice)
    if choice then apply(choice, { notify = true }) end
  end)
end

function M.load()
  local name = read_persisted() or config.default
  if apply(name, { persist = false }) then return end
  if name ~= config.default then apply(config.default) end
end

vim.api.nvim_create_user_command('Theme', function(opts)
  if opts.args == '' then
    M.select()
    return
  end
  M.set(opts.args, { notify = true })
end, {
  nargs = '?',
  complete = function(arg_lead)
    return vim.tbl_filter(function(theme) return theme:find(arg_lead, 1, true) == 1 end, themes)
  end,
  desc = 'Select or set the active theme',
})

vim.api.nvim_create_user_command('ThemeNext', function() M.cycle(1) end, { desc = 'Cycle to the next theme' })
vim.api.nvim_create_user_command('ThemePrev', function() M.cycle(-1) end, { desc = 'Cycle to the previous theme' })

vim.keymap.set('n', '<leader>uc', M.select, { desc = 'UI: [C]olorscheme picker' })
vim.keymap.set('n', '<leader>un', function() M.cycle(1) end, { desc = 'UI: [N]ext colorscheme' })
vim.keymap.set('n', '<leader>up', function() M.cycle(-1) end, { desc = 'UI: [P]revious colorscheme' })

pcall(function() require('which-key').add { { '<leader>u', group = '[U]I' } } end)

M.load()

return M
