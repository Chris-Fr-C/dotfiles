vim.pack.add({
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter-context", load = false },
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	once = true,
	callback = function()
		vim.cmd.packadd("treesitter-context")
		require("treesitter-context").setup({
			enable = true, -- Enable this plugin (Can be enabled/disabled via commands)
			max_lines = 3, -- How many lines the window should span. Values <= 0 mean no limit.
			min_window_height = 0, -- Minimum editor window height to enable context. Values <= 0 mean no limit.
			line_numbers = true,
			multiline_threshold = 20, -- Maximum number of lines to show for a single context
			trim_scope = "outer", -- Which context lines to discard if `max_lines` is exceeded
			mode = "cursor", -- Line used to calculate context. Choices: 'cursor', 'topline'
		})

		-- setup here
	end,
})
return {}
