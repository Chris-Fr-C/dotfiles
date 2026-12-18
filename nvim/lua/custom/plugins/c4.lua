vim.pack.add({
	{ src = "https://github.com/likec4/likec4.nvim", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = {
		 "c4",
	},
	once = true,
	callback = function()
		vim.cmd.packadd("likec4")
		require("likec4").setup({})
	end,
})

return {}
