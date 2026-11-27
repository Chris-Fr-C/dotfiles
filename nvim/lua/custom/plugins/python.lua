vim.pack.add({
	{ src = "https://github.com/linux-cultist/venv-selector.nvim", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "python" },
	once = true,
	callback = function()
		vim.cmd.packadd("venv-selector.nvim")
		-- Initialize venv-selector with default settings
		require("venv-selector").setup({})
	end,
})
return {}
