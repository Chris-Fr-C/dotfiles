vim.pack.add({
	{ src = "https://github.com/Kurama622/clean-diagnostic", load = false },
	{ src = "https://github.com/rachartier/tiny-inline-diagnostic.nvim", load = false },
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	once = true,
	callback = function()
        local containers = require("custom.config.keymap-containers")
		vim.cmd.packadd("clean-diagnostic")
		vim.cmd.packadd("tiny-inline-diagnostic")
		require("tiny-inline-diagnostic").setup()
		vim.diagnostic.config({ virtual_text = false }) -- Disable Neovim's default virtual text diagnostics

		-- Easily seing all diagnostics.
		local diag = require("clean-diagnostic")
		diag.setup({
			border = "rounded",
			min_severity = 4,
			max_width = 78,
			always_show_message = true,
		})
		vim.keymap.set("n", containers.local_leader.key .. "d", diag.show, { desc = "Show diagnostic" })

		vim.keymap.set("n", containers.code.key .. "x", "", { desc = "" })
	end,
})

return {}
