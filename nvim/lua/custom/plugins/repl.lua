vim.pack.add({
	{ src = "https://github.com/Olical/conjure", load = false },
	{ src = "https://github.com/tpope/vim-dispatch", load = false },
	{ src = "https://github.com/radenling/vim-dispatch-neovim", load = false },
	{ src = "https://github.com/clojure-vim/vim-jack-in", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "python", "lua", "javascript", "lisp", "typescript", "clojure" },
	once = true,
	callback = function()
		local containers = require("custom.config.keymap-containers")

		-- Must be set BEFORE packadd("conjure")
		vim.g["conjure#mapping#doc_word"] = "gk"
		vim.g["conjure#eval#inline#highlight"] = "Comment"
		-- vim.g["conjure#log#hud#enabled"] = false
		vim.g["conjure#mapping#prefix"] = containers.evaluate.key

		-- Load dependencies first, then Conjure (no .setup() call exists)
		vim.cmd.packadd("vim-dispatch")
		vim.cmd.packadd("vim-dispatch-neovim")
		vim.cmd.packadd("vim-jack-in")
		vim.cmd.packadd("conjure")

		vim.keymap.set(
			"n",
			containers.root.key .. "gk",
			"<cmd>ConjureDocWord<cr>",
			{ desc = "[g]et [k]nowledge / Doc" }
		)
		vim.keymap.set("n", containers.root.key .. "<C-Enter>", "<cmd>ConjureEvalBuf<cr>", { desc = "Evaluate buffer" })
		vim.keymap.set(
			"v",
			containers.root.key .. "<C-Enter>",
			"<cmd>ConjureEvalVisual<cr>",
			{ desc = "Evaluate buffer" }
		)
	end,
})
