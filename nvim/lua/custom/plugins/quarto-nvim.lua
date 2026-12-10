vim.pack.add({
	{ src = "https://github.com/quarto-dev/quarto-nvim", load = false },
	{ src = "https://github.com/jmbuhr/otter.nvim", load = true },
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "quarto" },
	once = true,
	callback = function()
		vim.cmd.packadd("quarto-nvim")
		require("quarto").setup({
			debug = false,
			closePreviewOnExit = true,
			lspFeatures = {
				enabled = true,
				chunks = "curly",
				languages = { "r", "python", "julia", "bash", "html" },
				diagnostics = {
					enabled = true,
					triggers = { "BufWritePost" },
				},
				completion = {
					enabled = true,
				},
			},
			codeRunner = {
				enabled = true,
				default_method = "slime", -- "molten", "slime", "iron" or <function>
				ft_runners = {}, -- filetype to runner, ie. `{ python = "molten" }`.
				-- Takes precedence over `default_method`
				never_run = { "yaml" }, -- filetypes which are never sent to a code runner
			},
		})
		local runner = require("quarto.runner")
		local containers = require("custom.config.keymap-containers")
		vim.keymap.set("n", containers.local_leader.key .. "r", "", { desc = "Run markdown ..." })
		vim.keymap.set("n", containers.local_leader.key .. "rc", runner.run_cell, { desc = "run cell", silent = true })
		vim.keymap.set(
			"n",
			containers.local_leader.key .. "ra",
			runner.run_above,
			{ desc = "run cell and above", silent = true }
		)
		vim.keymap.set(
			"n",
			containers.local_leader.key .. "rA",
			runner.run_all,
			{ desc = "run all cells", silent = true }
		)
		vim.keymap.set("n", containers.local_leader.key .. "rl", runner.run_line, { desc = "run line", silent = true })
		vim.keymap.set(
			"v",
			containers.local_leader.key .. "r",
			runner.run_range,
			{ desc = "run visual range", silent = true }
		)
		vim.keymap.set("n", containers.local_leader.key .. "rf", function()
			runner.run_all(true)
		end, { desc = "run all cells of all languages", silent = true })

		vim.api.nvim_create_user_command("QuartoPreviewFile", function()
			local file = vim.api.nvim_buf_get_name(0)

			if file == "" then
				vim.notify("No file open", vim.log.levels.ERROR)
				return
			end

			local notified = false

			vim.fn.jobstart({
				"quarto",
				"preview",
				file,
				"--to",
				"html",
				"--no-browser",
			}, {
				on_stdout = function(_, data)
					for _, line in ipairs(data) do
						local url = line:match("(https?://[%w%.:%-]+)")
						if url and not notified then
							notified = true
							vim.schedule(function()
								vim.notify("Quarto preview: " .. url, vim.log.levels.INFO)
							end)
						end
					end
				end,

				on_stderr = function(_, data)
					for _, line in ipairs(data) do
						local url = line:match("(https?://[%w%.:%-]+)")
						if url and not notified then
							notified = true
							vim.schedule(function()
								vim.notify("Quarto preview: " .. url, vim.log.levels.INFO)
							end)
						end
					end
				end,

				on_exit = function(_, code)
					if code ~= 0 then
						vim.schedule(function()
							vim.notify("Quarto exited: " .. code, vim.log.levels.ERROR)
						end)
					end
				end,
			})
		end, {})

		vim.keymap.set(
			"n",
			containers.local_leader.key .. "v",
			"<CMD>QuartoPreviewFile<CR>",
			{ desc = "Preview file", silent = true }
		)
	end,
})
