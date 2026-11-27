vim.pack.add({
	{ src = "https://github.com/CRAG666/code_runner.nvim", load = false },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "python", "rust", "java", "lisp", "typescript", "javascript", "lua" },
	once = true,
	callback = function()
		local containers = require("custom.config.keymap-containers")
		vim.cmd.packadd("code_runner")
		require("code_runner").setup({
			filetype = {
				python = "uv run",
				rust = {
					"cd $dir &&",
					"rustc $fileName &&",
					"$dir/$fileNameWithoutExt",
				},
			},
		})

		vim.keymap.set("n", containers.execute.key .. "f", "", { desc = "file" })
		vim.keymap.set("n", containers.execute.key .. "p", "", { desc = "project" })
	end,
})

return {}
