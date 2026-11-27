-- This one is to have nvim inside my browser
-- https://github.com/glacambre/firenvim
--
-- Configure Firenvim before or after vim.pack.add
vim.g.firenvim_config = {
  globalSettings = {
    alt = "all",
  },
  localSettings = {
    [".*"] = {
      cmdline = "neovim",
      content = "text",
      priority = 0,
      selector = 'textarea, div[contenteditable="true"], [role="textbox"]',
      takeover = "never",
    },
  },
}

vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == 'firenvim' and (kind == 'install' or kind == 'update') then
      if not ev.data.active then
        vim.cmd.packadd('firenvim')
      end
      vim.fn['firenvim#install'](0)
    end
  end,
})

vim.pack.add({
  'https://github.com/glacambre/firenvim',
})

-- Ensure firenvim is loaded immediately when launched by the browser
if vim.g.started_by_firenvim then
  vim.cmd.packadd('firenvim')
end
