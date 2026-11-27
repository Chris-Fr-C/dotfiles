vim.pack.add({
	{ src = "https://github.com/nvim-neotest/nvim-nio", load = false },
	{ src = "https://github.com/nvim-lua/plenary.nvim", load = false },
	{ src = "https://github.com/antoinemadec/FixCursorHold.nvim", load = false },
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter", load = false },
	{ src = "https://github.com/nvim-neotest/neotest", load = false },

	-- Language specifics
	{ src = "https://github.com/nvim-neotest/neotest-python", load = false },
	{ src = "https://github.com/alfaix/neotest-gtest", load = false },
	{ src = "https://github.com/Issafalcon/neotest-dotnet", load = false },
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	once = true,
	callback = function()
		vim.cmd.packadd("nvim-nio")
		vim.cmd.packadd("plenary.nvim")
		vim.cmd.packadd("FixCursorHold.nvim")
		vim.cmd.packadd("nvim-treesitter")
		vim.cmd.packadd("neotest")
		vim.cmd.packadd("neotest-python")
		vim.cmd.packadd("neotest-gtest")
		vim.cmd.packadd("neotest-dotnet")
		local containers = require("custom.config.keymap-containers")

		local neotest = require("neotest")
		neotest.setup({
			adapters = {
				require("neotest-python")({
					dap = { justMyCode = false },
				}),
				require("neotest-dotnet")({}),
			},
		})
		vim.keymap.set("n", containers.open.key .. "T", function()
			neotest.summary.toggle()
		end, { desc = "[T]ests" })
	end,
})
return {}
