-- For automatic math proofs.
vim.pack.add({
	{ src = "https://github.com/julian/lean.nvim", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "filetype" },
	once = true,
	callback = function()
		vim.cmd.packadd("lean.nvim")
	end,
})


return {}
