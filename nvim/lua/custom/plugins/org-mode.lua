-- https://nvim-orgmode.github.io/plugins.html
vim.pack.add({
	"https://github.com/nvim-orgmode/orgmode",
	"https://github.com/nvim-orgmode/org-bullets.nvim",
	"https://github.com/chipsenkbeil/org-roam.nvim",
	"https://github.com/dhruvasagar/vim-table-mode",
	"https://github.com/hamidi-dev/org-super-agenda.nvim",
	"https://github.com/nvim-orgmode/telescope-orgmode.nvim",
})

local containers = require("custom.config.keymap-containers")
local tom = require("telescope-orgmode")

-- Configure vim-table-mode globally to use Org-compatible separators
vim.g.table_mode_corner = "+"
vim.g.table_mode_separator = "|"
vim.g.table_mode_fillchar = "-"

require("org-bullets").setup()
require("org-super-agenda").setup({})

require("orgmode").setup({
	org_agenda_files = "~/orgfiles/**/*",
	org_default_notes_file = "~/orgfiles/refile.org",

	-- Direct TODO workflow states (no parenthetical letters so S-Left/S-Right cycles directly)
	org_todo_keywords = { "TODO", "NEXT", "IN-PROGRESS", "WAITING", "|", "DONE", "CANCELLED" },
	org_todo_keyword_faces = {
		NEXT = ":foreground #89b4fa :weight bold",
		["IN-PROGRESS"] = ":foreground #f9e2af :weight bold",
		WAITING = ":foreground #fab387 :weight bold",
		CANCELLED = ":foreground #6c7086 :slant italic",
	},
})

require("org-roam").setup({
	directory = "~/org_roam",
	org_files = {
		vim.fn.expand("./**/*.org"),
	},
	bindings = {
		prefix = containers.org.key,
	},
})

tom.setup({ adapter = "fzf-lua" })

-- Global Org / Org-Roam Keymaps
local org_prefix = containers.org.key
vim.keymap.set("n", org_prefix .. "f", function() require("org-roam").api.find_node() end, { desc = "Org-Roam Find Node" })
vim.keymap.set("n", org_prefix .. "o", "<cmd>OrgSuperAgenda<cr>", { silent = true, desc = "Super agenda" })
vim.keymap.set("n", org_prefix .. "fh", tom.search_headings, { desc = "Org headlines" })
vim.keymap.set("n", org_prefix .. "ft", tom.search_tags, { desc = "Org tags" })
vim.keymap.set("n", org_prefix .. "r", tom.refile_heading, { desc = "Org refile" })
vim.keymap.set("n", org_prefix .. "li", tom.insert_link, { desc = "Org insert link" })

-- Which-key / group labels
vim.keymap.set({ "i", "n" }, org_prefix .. "d", "", { desc = "daily" })
vim.keymap.set("n", org_prefix .. "l", "", { desc = "link" })
vim.keymap.set("n", org_prefix .. "x", "", { desc = "set" })
vim.keymap.set("n", org_prefix .. "n", "", { desc = "note" })

-- Helper: Generate v4 UUID & slugified CUSTOM_ID for the headline under cursor
local function insert_node_ids()
	local file = require("orgmode").files:get_current_file()
	if not file then return end

	local headline = file:get_closest_headline()
	if not headline then
		vim.notify("No Org headline found under cursor", vim.log.levels.WARN)
		return
	end

	math.randomseed(vim.uv.hrtime())
	local uuid = string.gsub("xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx", "[xy]", function(c)
		local v = (c == "x") and math.random(0, 0xf) or math.random(8, 0xb)
		return string.format("%x", v)
	end)

	local title = headline:get_title() or "node"
	local slug = title
		:lower()
		:gsub("[^%w%s%-_]", "")
		:gsub("[%s_]+", "-")
		:gsub("%-+", "-")
		:gsub("^%-+", "")
		:gsub("%-+$", "")

	if slug == "" then slug = "node" end

	local existing_id = headline:get_property("ID")
	if not existing_id or existing_id == "" then
		headline:set_property("ID", uuid)
	end

	headline:set_property("CUSTOM_ID", slug)
	vim.notify(string.format("Inserted ID & CUSTOM_ID (#%s)", slug), vim.log.levels.INFO)
end

-- Buffer-local Org keymaps
vim.api.nvim_create_autocmd("FileType", {
	pattern = "org",
	callback = function(args)
		local function map(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, silent = true, desc = desc })
		end

		local function org_action(action)
			return function()
				require("orgmode").action(action)
			end
		end

		-- Emacs-style Node Creation & TODO Cycling
		map({ "n", "i" }, "<M-CR>", org_action("org_mappings.meta_return"), "Insert Org Heading / Item")
		map({ "n", "i" }, "<M-S-CR>", org_action("org_mappings.insert_todo_heading"), "Insert Org TODO Heading")
		map({ "n", "i" }, "<S-Right>", org_action("org_mappings.todo_next_state"), "Next TODO State")
		map({ "n", "i" }, "<S-Left>", org_action("org_mappings.todo_prev_state"), "Previous TODO State")

		-- Emacs-style Structure Editing (Promote/Demote & Move Subtree)
		map({ "n", "i" }, "<M-h>", org_action("org_mappings.do_promote"), "Promote Org Heading")
		map({ "n", "i" }, "<M-l>", org_action("org_mappings.do_demote"), "Demote Org Heading")
		map({ "n", "i" }, "<M-j>", org_action("org_mappings.move_subtree_down"), "Move Org Subtree Down")
		map({ "n", "i" }, "<M-k>", org_action("org_mappings.move_subtree_up"), "Move Org Subtree Up")

		-- Navigation
		map("n", "J", org_action("org_mappings.next_visible_heading"), "Next Org Heading")
		map("n", "K", org_action("org_mappings.previous_visible_heading"), "Previous Org Heading")

		-- Open links at point
		map("n", containers.root.key .. "gd", org_action("org_mappings.open_at_point"), "Org Open Link")
		map("n", containers.root.key .. "<CR>", org_action("org_mappings.open_at_point"), "Org Open Link")
		map({ "n", "i" }, containers.root.key .. "<S-CR>", org_action("org_mappings.meta_return"), "Meta Return")

		-- Node ID / Property insertion
		map("n", org_prefix .. "i", "", "insert")
		map("n", org_prefix .. "ii", insert_node_ids, "Insert Node ID & Custom ID")
	end,
})

-- Experimental LSP support
vim.lsp.enable("org")

return {}
