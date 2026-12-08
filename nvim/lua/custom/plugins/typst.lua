vim.pack.add({
	{ src = "https://github.com/chomosuke/typst-preview.nvim", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "typst" },
	once = true,
	callback = function()
		vim.cmd.packadd("plugin.nvim")
		require("plugin").setup({})

		local containers = require("custom.config.keymap-containers")
		vim.keymap.set("n", containers.localleader.key .. "p", "TypstPreviewToggle", { desc = "" })
	end,
})

return {}
