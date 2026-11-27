vim.pack.add({
	{ src = "https://github.com/SmiteshP/nvim-navic", load = false },
	{ src="https://github.com/MunifTanjim/nui.nvim", load = false },
	{ src = "https://github.com/SmiteshP/nvim-navbuddy", load = false },
})

vim.api.nvim_create_autocmd({ "LspAttach" }, {
	once = true,
	callback = function()
		vim.cmd.packadd("nvim-navbuddy")
		local containers = require("custom.config.keymap-containers")
		local navbuddy = require("nvim-navbuddy")
		navbuddy.setup({ lsp = { auto_attach = true } })
		vim.keymap.set("n", containers.root.key .. "<C-a>", navbuddy.open, { desc = "navbuddy" })
	end,
})
