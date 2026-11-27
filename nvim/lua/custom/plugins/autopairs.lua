-- autopairs
-- https://github.com/windwp/nvim-autopairs

vim.pack.add({{ src = "https://github.com/windwp/nvim-autopairs", load = false }})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	once = true,
	callback = function()
		vim.cmd.packadd("nvim-autopairs")
		require("nvim-autopairs").setup({})
		-- setup here
	end,
})
return {}
