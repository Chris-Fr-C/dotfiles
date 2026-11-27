-- You can add your own plugins here or in other files in this directory!
--  I promise not to create any merge conflicts in this directory :)
--
-- See the kickstart.nvim README for more information

-- Iterate over all Lua files in the plugins directory and load them
local plugins_dir = vim.fs.joinpath(vim.fn.stdpath 'config', 'lua', 'custom', 'plugins')
for file_name, type in vim.fs.dir(plugins_dir, { follow = true }) do
  if (type == 'file' or type == 'link') and file_name:match '%.lua$' and file_name ~= 'init.lua' then
    local module = 'custom.plugins.' .. file_name:gsub('%.lua$', '')
    local ok, err = pcall(require, module)
    if not ok then
      vim.notify('Failed to load ' .. module .. ':\n' .. err, vim.log.levels.ERROR)
    end
  end
end
