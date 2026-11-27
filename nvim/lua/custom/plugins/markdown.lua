vim.pack.add({
	{ src = "https://github.com/OXY2DEV/markview.nvim", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "markdown" },
	once = true,
	callback = function()
		vim.cmd.packadd("markview.nvim")
		require("markview").setup({})
	end,
})


return true
