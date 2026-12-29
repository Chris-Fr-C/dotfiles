vim.pack.add({
	{ src = "https://github.com/dhruvasagar/vim-table-mode", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "markdown", "quarto" },
	once = true,
	callback = function()
		vim.cmd.packadd("vim-table-mode")
		-- require("vim-table-mode").setup({})

		-- Configure vim-table-mode globally to use Org-compatible separators
		vim.g.table_mode_corner = "|" -- +"
		vim.g.table_mode_separator = "|"
		vim.g.table_mode_fillchar = "-"
		local containers = require("custom.config.keymap-containers")
		vim.keymap.set("n", containers.local_leader.key .. "t", "<CMD>TableModeToggle<CR>", { desc = "Toggle table mode" })
	end,
})
