-- CMake projects: configure, build, run and debug from nvim (keys <leader>c…).
-- Open nvim from the project root (the folder with the top CMakeLists.txt).
-- New projects come from `cpp-new` (dotfiles bin/), which writes
-- CMakePresets.json with `debug` and `release` presets (Ninja, build/<preset>).
-- Projects without presets use build/<BuildType> instead.
-- Everything cmake-tools runs is logged in the *cmake-tools* buffer.
vim.pack.add { require('config.pack').gh 'Civitasv/cmake-tools.nvim' } -- needs plenary (plugins/telescope.lua)

require('cmake-tools').setup {
  cmake_use_preset = true,
  cmake_regenerate_on_save = true, -- re-run configure when CMakeLists.txt is saved
  cmake_generate_options = { '-DCMAKE_EXPORT_COMPILE_COMMANDS=1' },
  cmake_build_directory = 'build/${variant:buildType}',
  -- Link build/<preset>/compile_commands.json into the project root so clangd
  -- knows the include paths and flags.
  cmake_compile_commands_options = { action = 'soft_link', target = vim.uv.cwd },
  -- Debug through the GDB adapter from plugins/debug.lua. Program output shows
  -- in the dap-ui console panel.
  cmake_dap_configuration = {
    name = 'cpp',
    type = 'gdb',
    request = 'launch',
    stopAtBeginningOfMainSubprogram = false,
  },
}

-- clangd reads compile_commands.json only when it starts, so a project opened
-- before its first configure keeps showing "file not found" errors. Watch the
-- project root and restart clangd whenever that file appears or changes,
-- whether nvim (cmake-tools) or a terminal (./run, cmake --preset) configured.
local function watch_compile_commands(root)
  local watcher = vim.uv.new_fs_event()
  if not watcher then return end
  local timer = vim.uv.new_timer()
  watcher:start(root, {}, function(err, filename)
    if err or filename ~= 'compile_commands.json' then return end
    timer:start(500, 0, vim.schedule_wrap(function() -- configure touches it several times
      if #vim.lsp.get_clients { name = 'clangd' } > 0 then
        vim.cmd 'lsp restart clangd'
        vim.notify('compile_commands.json changed, restarted clangd', vim.log.levels.INFO)
      end
    end))
  end)
end
if vim.uv.fs_stat(vim.uv.cwd() .. '/CMakeLists.txt') then watch_compile_commands(vim.uv.cwd()) end

local function map(lhs, cmd, desc) vim.keymap.set('n', lhs, '<cmd>' .. cmd .. '<CR>', { desc = 'CMake: ' .. desc }) end
map('<leader>cg', 'CMakeGenerate', '[G]enerate (configure)')
map('<leader>cb', 'CMakeBuild', '[B]uild')
map('<leader>cr', 'CMakeRun', 'Build and [R]un')
map('<leader>cd', 'CMakeDebug', 'Build and [D]ebug')
map('<leader>ca', 'CMakeLaunchArgs', 'Set run [A]rguments')
map('<leader>ct', 'CMakeSelectLaunchTarget', 'Select [T]arget to run')
map('<leader>cp', 'CMakeSelectConfigurePreset', 'Select [P]reset (debug/release)')
map('<leader>cc', 'CMakeClean', '[C]lean')
map('<leader>cl', 'CMakeRunTest', 'Run tests (ctest)')
pcall(function() require('which-key').add { { '<leader>c', group = '[C]Make' } } end)
