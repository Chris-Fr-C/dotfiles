vim.pack.add({
	{ src = "https://github.com/Allaman/emoji.nvim", load = false },
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	once = true,
	callback = function()
		vim.cmd.packadd("emoji")
		require("emoji").setup({})

		vim.api.nvim_create_user_command("Emoji", function()
		    require("telescope").load_extension("emoji")
		    require("telescope").extensions.emoji.emoji()
		end, { desc = "Open Telescope emoji picker" })

	end,
})
