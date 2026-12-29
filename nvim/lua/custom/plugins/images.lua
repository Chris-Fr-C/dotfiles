vim.pack.add({
	{ src = "https://github.com/3rd/image.nvim", load = false },
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	once = true,
	callback = function()
		vim.cmd.packadd("image.nvim")
		require("image").setup({
			backend = "sixel", -- or kitty or ueberzug
			integrations = {
				markdown = {
					enabled = true,
					clear_in_insert_mode = false,
					download_remote_images = true,
					only_render_image_at_cursor = false,
					only_render_image_at_cursor_mode = "popup", -- or "inline"
					floating_windows = false, -- if true, images will be rendered in floating markdown windows
					filetypes = { "markdown", "quarto", "vimwiki" }, -- markdown extensions (ie. quarto) can go here
				},
			},
		})
	end,
})
