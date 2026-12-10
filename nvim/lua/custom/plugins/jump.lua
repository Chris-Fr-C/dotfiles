vim.pack.add({
	{ src = "https://github.com/johnpmitsch/vai.nvim", load = false },
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	once = true,
	callback = function()
		vim.cmd.packadd("'")
		require('vai').setup({
		  -- trigger = '\\',           -- trigger key
		  trigger = 'q',           -- trigger key
		  sweet_spot_start = 6,     -- easiest combos start here
		  sweet_spot_end = 15,      -- easiest combos end here
		  labels = {                -- customize letters (e.g., for Dvorak)
			'a', 's', 'd', 'f','g','h','j','k','l'
		  },
		})
		local containers = require("custom.config.keymap-containers")
		vim.keymap.set("n", containers.code.key .. "x", "", { desc = "" })
	end,
})
