vim.pack.add({
	{ src = "https://github.com/kkoomen/vim-doge", load = false },
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	once = true,
	callback = function()
		-- Set Vimscript globals BEFORE packadd runs plugin/doge.vim
		vim.g.doge_enable_mappings = 0
		vim.g.doge_doc_standard_cs = "xmldoc"
		vim.g.doge_doc_standard_python = "google"

		vim.cmd.packadd("vim-doge")

		local containers = require("custom.config.keymap-containers")

		-- Generate comment for current line
		vim.keymap.set("n", containers.generate.key .. "d", "<Plug>(doge-generate)", { desc = "[d]ocumentation" })
		vim.keymap.set("n", containers.generate.key .. "i", "<cmd>DogeInstall<CR>", { desc = "documentation [i]nstall" })

		-- Interactive mode comment todo-jumping
		vim.keymap.set("n", containers.root.key .. "<TAB>", "<Plug>(doge-comment-jump-forward)")
		vim.keymap.set("n", containers.root.key .. "<S-TAB>", "<Plug>(doge-comment-jump-backward)")
		vim.keymap.set("i", containers.root.key .. "<TAB>", "<Plug>(doge-comment-jump-forward)")
		vim.keymap.set("i", containers.root.key .. "<S-TAB>", "<Plug>(doge-comment-jump-backward)")
		vim.keymap.set("x", containers.root.key .. "<TAB>", "<Plug>(doge-comment-jump-forward)")
		vim.keymap.set("x", containers.root.key .. "<S-TAB>", "<Plug>(doge-comment-jump-backward)")
	end,
})
