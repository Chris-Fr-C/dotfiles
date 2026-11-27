vim.api.nvim_create_autocmd("FileType", {
	pattern = { "gleam" },
	once = true,
	callback = function()
		-- Gleam is not available with Mason anymore.
		vim.lsp.enable('gleam')
	end,
})
