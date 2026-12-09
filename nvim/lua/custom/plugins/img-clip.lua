vim.pack.add({
	{ src = "https://github.com/hakonharnes/img-clip.nvim", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "typst", "markdown", "org", "rst" },
	once = true,
	callback = function()
		vim.cmd.packadd("img-clip")
		require("img-clip").setup({})

		local containers = require("custom.config.keymap-containers")
		vim.keymap.set("n", containers.local_leader.key .. "p", "<cmd>PasteImage<cr>", { desc = "Paste image from system clipboard" })
	end,
})
