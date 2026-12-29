local containers = require("custom.config.keymap-containers")

vim.g.maplocalleader = containers.local_leader.key

vim.opt.timeoutlen = 100 -- Wait n ms instead of 1000ms for key mappings

local core = require("custom.config.core")
-- Save
vim.keymap.set("n", "<C-s>", function()
	vim.cmd("w!")
	core.notify("Saved", "Saved file", "INFO", "virtualtext")
end, { desc = "[S]ave (force)" })

-- Concatenate the prefix with "u" (Resulting in for example '<leader>cu')
vim.keymap.set("n", containers.config_vim.key .. "u", function()
	vim.pack.update()
end, { desc = "[U]pdate vim.pack packages" })
vim.keymap.set("n", containers.config_vim.key .. "r", ":source $MYVIMRC<CR>", { desc = "[r]eload" })

-- Quit shortcuts
vim.keymap.set("n", containers.quit.key .. "a", "<cmd>qa!<cr>", { desc = "[a]ll" })
vim.keymap.set("n", containers.root.key .. "<C-A-q>", "<cmd>qa!<cr>", { desc = "Quit all" })

-- When closing the last buffer if only neotree was open it caused some issues so i rewrote it.
vim.keymap.set("n", containers.quit.key .. "b", "<cmd>q!<cr>", { desc = "buffer" })
vim.keymap.set("n", containers.window.key .. "q", "<cmd>q!<cr>", { desc = "buffer" })

vim.keymap.set("n", containers.quit.key .. "q", "<cmd>qa!<cr>", { desc = "Quit vim" })
vim.keymap.set("n", containers.quit.key .. "o", "<cmd>only!<cr>", { desc = "Others" })

-- Root shortcuts:
local scratch_buf = nil

vim.keymap.set("n", containers.root.key .. "<C-q>", function()
	local current = vim.api.nvim_get_current_buf()

	if not scratch_buf or not vim.api.nvim_buf_is_valid(scratch_buf) then
		scratch_buf = vim.api.nvim_create_buf(false, true)
	end

	if current == scratch_buf then
		return
	end

	vim.api.nvim_win_set_buf(0, scratch_buf)
	vim.api.nvim_buf_delete(current, { force = true })
end, { desc = "Close buffer without closing window" })
-- If I wanted to force close the window too vim.keymap.set("n", containers.root.key .. "<C-q>", "<cmd>bd!<cr>", { desc = "Close buffer" })
--
vim.keymap.set("n", containers.root.key .. "<A-q>", "<cmd>qa!<cr>", { desc = "Close all" })
vim.keymap.set("n", containers.root.key .. "<leader>-", "<cmd>split<cr>", { desc = "Up/Down split" })
vim.keymap.set("n", containers.root.key .. "<leader>|", "<cmd>vsplit<cr>", { desc = "Left/Right split" })

-- Global search (forward + backward) using 'f'
vim.keymap.set({ "n", "x", "o" }, containers.root.key .. "f", function()
	require("flash").jump()
end, { desc = "Flash Jump (Forward/Backward)" })

--  Map 'F' to do a Treesitter scope jump if i want to reuse the key
vim.keymap.set({ "n", "x", "o" }, containers.root.key .. "F", function()
	require("flash").treesitter()
end, { desc = "Flash Treesitter" })

vim.keymap.set("n", containers.window.key .. "l", "<cmd>vsplit<cr>", { desc = "Left/Right split" })
vim.keymap.set("n", containers.window.key .. "j", "<cmd>split<cr>", { desc = "Up/Down split" })
vim.keymap.set("n", containers.window.key .. "n", "<cmd>enew<cr>", { desc = "[n]ew buffer" })
vim.keymap.set("n", containers.window.key .. "t", "<cmd>tabnew<cr>", { desc = "[t]ab" })

-- Recording with q is super annoying so changinr it.
-- Deactivate 'q' from recording macros
vim.keymap.set("n", containers.root.key .. "q", "<Nop>", { desc = "Disable default macro recording" })
vim.keymap.set("n", containers.root.key .. "<A-r>", "q", { desc = "Record macro" })

-- Clipboard is annoying when pasting. Only using X to cut.
-- Remap 'd' (and visual 'd') to delete to the blackhole register
vim.keymap.set({ "n", "v" }, "d", '"_d', { noremap = true })
vim.keymap.set({ "n", "v" }, "D", '"_D', { noremap = true })
vim.keymap.set({ "n", "v" }, "dd", '"_dd', { noremap = true })

-- Ensure 'x' explicitly cuts to the system clipboard / default register
vim.keymap.set({ "n", "v" }, "x", '"+x', { noremap = true })

-- Buffer navigation
-- -- Navigate buffers using Shift + H and Shift + L
vim.keymap.set("n", containers.root.key .. "H", ":bprevious<CR>", { silent = true, desc = "Previous buffer" })
vim.keymap.set("n", containers.root.key .. "L", ":bnext<CR>", { silent = true, desc = "Next buffer" })

-- Tab navigation
vim.keymap.set("n", containers.root.key .. "<Tab>", ":tabnext<CR>", { silent = true, desc = "Next tab" })
vim.keymap.set("n", containers.root.key .. "<S-Tab>", ":tabprevious<CR>", { silent = true, desc = "Previous tab" })

-- Folding
vim.opt.foldmethod = "indent"
vim.opt.foldenable = true
vim.opt.foldlevel = 99

-- Toggle fold at cursor position with Ctrl + Tab
vim.keymap.set("n", "<C-Space>", "za", {
	desc = "Toggle fold at cursor",
	silent = true,
}) -- Folding unfolding

-- Indent but keep visual mode
vim.keymap.set("x", ">", ">gv", { desc = "Indent and keep selection" })
vim.keymap.set("x", "<", "<gv", { desc = "Dedent and keep selection" })

-- Multicursor since nvim 0.13
vim.keymap.set("n", containers.local_leader.key .. "x", function()
	vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace("nvim.multicursor"), 0, -1)
end, {
	desc = "Clear multicursors",
})
return {}
