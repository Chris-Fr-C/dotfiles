-- ~/.config/nvim/lua/trilium.lua
-- Requires: plenary.nvim, telescope.nvim, neo-tree.nvim (and optionally fzf-lua & pandoc)
local enable = true
if not enable then
	return {}
end

local container = require("custom.config.keymap-containers")
local curl = require("plenary.curl")
local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")
local previewers = require("telescope.previewers")

local M = {}

-- Configuration & Paths
local trilium_url = os.getenv("TRILIUM_ETAPI_URL") or "http://localhost:37840/etapi"
local trilium_token = os.getenv("TRILIUM_ETAPI_TOKEN")
local cache_dir = vim.fn.stdpath("cache") .. "/trilium"
local state_dir = vim.fn.stdpath("state") .. "/trilium"
local workspace_file = state_dir .. "/workspace.json"
local use_pandoc = vim.fn.executable("pandoc") == 1

vim.fn.mkdir(cache_dir, "p")
vim.fn.mkdir(state_dir, "p")

-- Cached note index for fast autocomplete without blocking keystrokes
local cached_notes_index = {}

-- State Persistence
local function load_workspace()
	if vim.fn.filereadable(workspace_file) ~= 1 then
		return { noteId = "root", title = "Root (All Notes)" }
	end

	local content = table.concat(vim.fn.readfile(workspace_file), "\n")
	local ok, decoded = pcall(vim.fn.json_decode, content)
	if ok and decoded and decoded.noteId then
		return decoded
	end

	return { noteId = "root", title = "Root (All Notes)" }
end

local function save_workspace(note_id, title)
	local payload = { noteId = note_id, title = title or note_id }
	vim.fn.writefile({ vim.fn.json_encode(payload) }, workspace_file)
	return payload
end

local current_workspace = load_workspace()

-- Formatting & Sanitization Helpers
local function sanitize(str)
	return (str:gsub("[^%w%-%_%.]", "_"))
end

local function html_to_md(html)
	if not html or html == "" then
		return html
	end
	if use_pandoc then
		return vim.fn.system({ "pandoc", "-f", "html", "-t", "gfm", "--wrap=none" }, html)
	end

	local text = html
		:gsub("<h1[^>]*>(.-)</h1>", "# %1\n\n")
		:gsub("<h2[^>]*>(.-)</h2>", "## %1\n\n")
		:gsub("<h3[^>]*>(.-)</h3>", "### %1\n\n")
		:gsub("<h4[^>]*>(.-)</h4>", "#### %1\n\n")
		:gsub("<strong[^>]*>(.-)</strong>", "**%1**")
		:gsub("<b[^>]*>(.-)</b>", "**%1**")
		:gsub("<em[^>]*>(.-)</em>", "*%1*")
		:gsub("<i[^>]*>(.-)</i>", "*%1*")
		:gsub("<code[^>]*>(.-)</code>", "`%1`")
		:gsub("<li[^>]*>(.-)</li>", "- %1\n")
		:gsub("<br%s*/?>", "\n")
		:gsub("</p>", "\n\n")
		:gsub("</div>", "\n")
		:gsub("<[^>]+>", "")
		:gsub("&nbsp;", " ")
		:gsub("&lt;", "<")
		:gsub("&gt;", ">")
		:gsub("&quot;", '"')
		:gsub("&amp;", "&")

	return text:gsub("\n\n\n+", "\n\n"):gsub("^%s+", ""):gsub("%s+$", "")
end

local function line_to_html(line)
	local l = line:gsub("%*%*(.-)%*%*", "<strong>%1</strong>")
		:gsub("%*(.-)%*", "<em>%1</em>")
		:gsub("`(.-)`", "<code>%1</code>")

	if l:match("^####%s+") then
		return "<h4>" .. l:gsub("^####%s+", "") .. "</h4>"
	end
	if l:match("^###%s+") then
		return "<h3>" .. l:gsub("^###%s+", "") .. "</h3>"
	end
	if l:match("^##%s+") then
		return "<h2>" .. l:gsub("^##%s+", "") .. "</h2>"
	end
	if l:match("^#%s+") then
		return "<h1>" .. l:gsub("^#%s+", "") .. "</h1>"
	end
	if l:match("^%-%s+") then
		return "<li>" .. l:gsub("^%-%s+", "") .. "</li>"
	end
	if l ~= "" then
		return "<p>" .. l .. "</p>"
	end
	return nil
end

local function md_to_html(md)
	if not md or md == "" then
		return md
	end
	if use_pandoc then
		return vim.fn.system({ "pandoc", "-f", "gfm", "-t", "html" }, md)
	end

	local out = {}
	for _, line in ipairs(vim.split(md, "\n", { plain = true })) do
		local html_line = line_to_html(line)
		if html_line then
			table.insert(out, html_line)
		end
	end
	return table.concat(out, "\n")
end

-- ETAPI Helpers
local http_methods = {
	GET = curl.get,
	POST = curl.post,
	PUT = curl.put,
	PATCH = curl.patch,
	DELETE = curl.delete,
}

local function api_request(method, endpoint, body, content_type)
	if not trilium_token or trilium_token == "" then
		vim.notify("TRILIUM_ETAPI_TOKEN environment variable is not set!", vim.log.levels.ERROR)
		return nil
	end

	local fn = http_methods[method]
	if not fn then
		return nil
	end

	local headers = { Authorization = trilium_token }
	if content_type then
		headers["Content-Type"] = content_type
	end

	local res = fn({
		url = trilium_url .. endpoint,
		headers = headers,
		body = body,
	})

	if not res or res.status >= 400 then
		local err = res and (res.status .. ": " .. (res.body or "")) or "Request failed"
		vim.notify("Trilium ETAPI Error [" .. method .. " " .. endpoint .. "]: " .. err, vim.log.levels.ERROR)
		return nil
	end

	return res.body
end

local function fetch_note_meta(note_id)
	local raw = api_request("GET", "/notes/" .. note_id)
	return raw and vim.fn.json_decode(raw) or nil
end

local function fetch_note_content(note_id, is_html)
	local content = api_request("GET", "/notes/" .. note_id .. "/content")
	if not content then
		return nil
	end
	return is_html and html_to_md(content) or content
end

-- Build Full Hierarchical Prefix Paths for Notes
local function enrich_with_full_paths(notes)
	local by_id = {}
	for _, n in ipairs(notes) do
		by_id[n.noteId] = n
	end

	local path_cache = {}
	local slash_cache = {}

	local function resolve_paths(note_id, visited)
		if path_cache[note_id] then
			return path_cache[note_id], slash_cache[note_id]
		end
		local note = by_id[note_id]
		if not note then
			return nil, nil
		end

		visited = visited or {}
		if visited[note_id] then
			return note.title, note.title
		end
		visited[note_id] = true

		local parent_id = note.parentNoteIds and note.parentNoteIds[1]
		if not parent_id or parent_id == "root" or parent_id == current_workspace.noteId or not by_id[parent_id] then
			path_cache[note_id] = note.title
			slash_cache[note_id] = note.title
			return note.title, note.title
		end

		local parent_display, parent_slash = resolve_paths(parent_id, visited)
		local display_full = parent_display and (parent_display .. " / " .. note.title) or note.title
		local slash_full = parent_slash and (parent_slash .. "/" .. note.title) or note.title

		path_cache[note_id] = display_full
		slash_cache[note_id] = slash_full
		return display_full, slash_full
	end

	for _, note in ipairs(notes) do
		local display_full, slash_full = resolve_paths(note.noteId)
		note.full_path = display_full or note.title
		note.slash_path = slash_full or note.title
	end

	return notes
end

local function fetch_notes(search_expr, ignore_workspace)
	local query = search_expr or "note.noteId != ''"
	if not ignore_workspace and current_workspace.noteId ~= "root" then
		query = string.format("(%s) AND note.ancestors.noteId = '%s'", query, current_workspace.noteId)
	end

	local endpoint = "/notes?search=" .. vim.uri_encode(query) .. "&includeArchived=true&limit=10000"
	local raw = api_request("GET", endpoint)
	if not raw then
		return nil
	end

	local data = vim.fn.json_decode(raw)
	local results = {}
	for _, note in ipairs(data.results or {}) do
		if not note.noteId:match("^_") then
			table.insert(results, note)
		end
	end

	enrich_with_full_paths(results)
	if not search_expr or search_expr == "note.noteId != ''" then
		cached_notes_index = results
	end

	return results
end

local function ensure_notes_index()
	if #cached_notes_index == 0 then
		fetch_notes("note.noteId != ''", false)
	end
	return cached_notes_index
end

-- Picker Helpers (fzf-lua with Telescope fallback)
local function format_note_label(note)
	if note.display then
		return note.display
	end
	local label_title = note.full_path or note.title
	return string.format("%s  [%s]", label_title, note.noteId)
end

local function open_telescope_picker(prompt_title, notes, on_select, with_preview)
	local previewer = nil
	if with_preview then
		previewer = previewers.new_buffer_previewer({
			title = "Note Preview",
			define_preview = function(self, entry)
				local content = fetch_note_content(entry.value.noteId, entry.value.mime == "text/html") or ""
				vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, vim.split(content, "\n"))
				vim.bo[self.state.bufnr].filetype = "markdown"
			end,
		})
	end

	pickers
		.new({}, {
			prompt_title = prompt_title,
			finder = finders.new_table({
				results = notes,
				entry_maker = function(note)
					local label = format_note_label(note)
					return {
						value = note,
						display = label,
						ordinal = (note.full_path or note.title) .. " " .. note.noteId,
					}
				end,
			}),
			sorter = conf.generic_sorter({}),
			previewer = previewer,
			attach_mappings = function(prompt_bufnr)
				actions.select_default:replace(function()
					actions.close(prompt_bufnr)
					local selection = action_state.get_selected_entry()
					if selection then
						on_select(selection.value)
					end
				end)
				return true
			end,
		})
		:find()
end

local function pick_note(prompt_title, notes, on_select, with_preview)
	local has_fzf, fzf = pcall(require, "fzf-lua")
	if not has_fzf then
		open_telescope_picker(prompt_title, notes, on_select, with_preview)
		return
	end

	local entries = {}
	local note_map = {}
	for _, note in ipairs(notes) do
		local label = format_note_label(note)
		table.insert(entries, label)
		note_map[label] = note
	end

	local opts = {
		prompt = prompt_title .. "> ",
		actions = {
			["default"] = function(selected)
				local note = note_map[selected[1]]
				if note then
					on_select(note)
				end
			end,
		},
	}

	if with_preview then
		opts.preview = function(items)
			local note = note_map[items[1]]
			if not note then
				return ""
			end
			return fetch_note_content(note.noteId, note.mime == "text/html") or ""
		end
	end

	fzf.fzf_exec(entries, opts)
end

-- Autocomplete (Buffer Omnifunc & Note Path Completion)
function M.TriliumOmnifunc(findstart, base)
	if findstart == 1 then
		local line = vim.api.nvim_get_current_line()
		local col = vim.api.nvim_win_get_cursor(0)[2]
		local before_cursor = line:sub(1, col)

		local bracket_start = before_cursor:match("()%[%[[^%]]*$")
		if bracket_start then
			return bracket_start - 1
		end
		local word_start = before_cursor:match("()[%w%-%_/]+$")
		return word_start and (word_start - 1) or col
	end

	local notes = ensure_notes_index()
	local query = base:gsub("^%[%[", ""):lower()
	local matches = {}

	for _, note in ipairs(notes) do
		local full = note.full_path or note.title
		if query == "" or full:lower():find(query, 1, true) then
			table.insert(matches, {
				word = string.format("[%s](#%s)", note.title, note.noteId),
				abbr = full,
				menu = "[" .. note.noteId .. "]",
				icase = 1,
			})
		end
	end

	return matches
end

function M.TriliumPathComplete(arg_lead)
	local notes = ensure_notes_index()
	local lower_lead = arg_lead:lower()
	local seen = {}
	local matches = {}

	for _, note in ipairs(notes) do
		local candidate = (note.slash_path or note.title) .. "/"
		if not seen[candidate] and candidate:lower():sub(1, #lower_lead) == lower_lead then
			seen[candidate] = true
			table.insert(matches, candidate)
		end
	end

	table.sort(matches)
	return matches
end

function M.TriliumInsertLink()
	local notes = fetch_notes("note.noteId != ''", false)
	if not notes or #notes == 0 then
		vim.notify("No notes found to link.", vim.log.levels.INFO)
		return
	end

	pick_note("Insert Link to Note", notes, function(note)
		local link = string.format("[%s](#%s)", note.title, note.noteId)
		vim.api.nvim_put({ link }, "c", true, true)
	end, true)
end

-- Core Note Operations
local function resolve_extension(meta)
	if meta.mime == "text/html" then
		return "md"
	end
	if meta.mime == "text/x-markdown" or meta.type == "code" then
		return (meta.mime and meta.mime:match("/([%w%-]+)$")) or "md"
	end
	return "txt"
end

local function setup_note_buffer(bufnr, note_id, is_html)
	vim.bo[bufnr].modified = false
	vim.bo[bufnr].omnifunc = "v:lua.TriliumOmnifunc"
	vim.b[bufnr].trilium_note_id = note_id
	vim.b[bufnr].trilium_is_html = is_html

	vim.keymap.set("i", "[[", "[[<C-x><C-o>", { buffer = bufnr, desc = "Trilium note link autocomplete" })

	local group = vim.api.nvim_create_augroup("TriliumNote_" .. note_id, { clear = true })
	vim.api.nvim_create_autocmd("BufWriteCmd", {
		group = group,
		buffer = bufnr,
		callback = function()
			M.TriliumSaveNote(bufnr)
		end,
	})
end

function M.TriliumOpenNote(note_id, title)
	local meta = fetch_note_meta(note_id)
	if not meta then
		return
	end

	local is_html = (meta.mime == "text/html")
	local content = fetch_note_content(note_id, is_html)
	if content == nil then
		return
	end

	local note_title = title or meta.title or note_id
	local filepath = string.format("%s/%s__%s.%s", cache_dir, sanitize(note_title), note_id, resolve_extension(meta))

	vim.cmd("edit " .. vim.fn.fnameescape(filepath))
	local bufnr = vim.api.nvim_get_current_buf()

	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, vim.split(content, "\n", { plain = true }))
	setup_note_buffer(bufnr, note_id, is_html)

	if #cached_notes_index == 0 then
		vim.schedule(ensure_notes_index)
	end
end

function M.TriliumSaveNote(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	local note_id = vim.b[bufnr].trilium_note_id
	if not note_id then
		vim.notify("Current buffer is not a Trilium note.", vim.log.levels.WARN)
		return
	end

	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
	local content = table.concat(lines, "\n")
	if vim.b[bufnr].trilium_is_html then
		content = md_to_html(content)
	end

	if api_request("PUT", "/notes/" .. note_id .. "/content", content, "text/plain") ~= nil then
		vim.bo[bufnr].modified = false
		vim.notify("Saved note to Trilium (" .. note_id .. ")", vim.log.levels.INFO)
	end
end

-- Hierarchical Note Creation
local function split_path(input)
	local parts = {}
	for part in input:gmatch("[^/]+") do
		local trimmed = vim.trim(part)
		if trimmed ~= "" then
			table.insert(parts, trimmed)
		end
	end
	return parts
end

local function find_child_by_title(parent_id, title)
	local parent = fetch_note_meta(parent_id)
	if not parent or not parent.childNoteIds then
		return nil
	end

	for _, child_id in ipairs(parent.childNoteIds) do
		local child = fetch_note_meta(child_id)
		if child and child.title == title then
			return child
		end
	end
	return nil
end

local function create_single_note(parent_id, title)
	local payload = vim.fn.json_encode({
		parentNoteId = parent_id,
		title = title,
		type = "text",
		content = "",
	})
	local raw = api_request("POST", "/create-note", payload, "application/json")
	local data = raw and vim.fn.json_decode(raw) or nil
	return data and data.note or nil
end

function M.TriliumCreateNote(parent_id)
	ensure_notes_index()

	local ok, input = pcall(vim.fn.input, {
		prompt = "New Note Path (in " .. current_workspace.title .. "): ",
		completion = "customlist,v:lua.TriliumPathComplete",
	})
	if not ok or not input then
		return
	end

	local parts = split_path(input)
	if #parts == 0 then
		return
	end

	local current_parent = parent_id or current_workspace.noteId
	local created_note = nil

	for i, title in ipairs(parts) do
		local existing = (i < #parts) and find_child_by_title(current_parent, title) or nil
		if existing then
			current_parent = existing.noteId
		else
			created_note = create_single_note(current_parent, title)
			if not created_note then
				return
			end
			current_parent = created_note.noteId
		end
	end

	if created_note then
		cached_notes_index = {}
		vim.notify("Created note: " .. table.concat(parts, " / "), vim.log.levels.INFO)
		M.TriliumOpenNote(created_note.noteId, created_note.title)
	end
end

-- Search & Fuzzy Find
function M.TriliumSearch(query)
	query = query or vim.fn.input("Trilium Search [" .. current_workspace.title .. "]: ")
	if query == "" then
		return
	end

	local results = fetch_notes(query, false)
	if not results or #results == 0 then
		vim.notify("No Trilium notes found for: " .. query, vim.log.levels.INFO)
		return
	end

	pick_note("Trilium Search [" .. current_workspace.title .. "]", results, function(note)
		M.TriliumOpenNote(note.noteId, note.title)
	end, true)
end

function M.TriliumFuzzyFind()
	vim.notify("Fetching notes in [" .. current_workspace.title .. "]...", vim.log.levels.INFO)
	local results = fetch_notes("note.noteId != ''", false)
	if not results or #results == 0 then
		vim.notify("No notes found in workspace: " .. current_workspace.title, vim.log.levels.INFO)
		return
	end

	pick_note("Trilium (" .. current_workspace.title .. ")", results, function(note)
		M.TriliumOpenNote(note.noteId, note.title)
	end, true)
end

-- Workspace Hoisting
local function apply_workspace(note_id, title)
	local resolved_title = (note_id == "root") and "Root (All Notes)" or (title or note_id)
	current_workspace = save_workspace(note_id, resolved_title)
	cached_notes_index = {}
	vim.notify("Trilium workspace hoisted to: " .. resolved_title, vim.log.levels.INFO)
end

function M.TriliumWorkspace(note_id)
	if note_id and note_id ~= "" then
		if note_id == "root" then
			apply_workspace("root")
			return
		end
		local meta = fetch_note_meta(note_id)
		if meta then
			apply_workspace(meta.noteId, meta.title)
		end
		return
	end

	vim.notify("Loading notes for workspace selection...", vim.log.levels.INFO)
	local results = fetch_notes("note.noteId != ''", true)
	if not results then
		return
	end

	table.insert(results, 1, {
		noteId = "root",
		title = "[Reset to Root (All Notes)]",
		full_path = "[Reset to Root (All Notes)]",
	})
	for _, note in ipairs(results) do
		local marker = (note.noteId == current_workspace.noteId) and " *ACTIVE*" or ""
		note.display = string.format("%s  [%s]%s", note.full_path or note.title, note.noteId, marker)
	end

	pick_note("Hoist Workspace (" .. current_workspace.title .. ")", results, function(note)
		apply_workspace(note.noteId, note.title)
	end, false)
end

-- Neo-tree Hierarchy View
local function build_tree_cache(note_id, current_path, depth, max_depth)
	if depth > max_depth then
		return
	end

	local note = fetch_note_meta(note_id)
	if not note or not note.childNoteIds or #note.childNoteIds == 0 then
		return
	end

	local folder_path = current_path .. "/" .. sanitize(note.title)
	vim.fn.mkdir(folder_path, "p")

	for _, child_id in ipairs(note.childNoteIds) do
		local child = fetch_note_meta(child_id)
		if child then
			local stub = string.format("%s/%s__%s.trilium", folder_path, sanitize(child.title), child.noteId)
			vim.fn.writefile({}, stub)
			build_tree_cache(child_id, folder_path, depth + 1, max_depth)
		end
	end
end

local function setup_tree_stub_autocmds(tree_dir)
	local group = vim.api.nvim_create_augroup("TriliumTreeStubs", { clear = true })
	vim.api.nvim_create_autocmd("BufReadCmd", {
		group = group,
		pattern = tree_dir .. "/**/*.trilium",
		callback = function(ev)
			local note_id = vim.fn.fnamemodify(ev.file, ":t:r"):match("__([^_]+)$")
			local stub_buf = ev.buf
			if not note_id then
				return
			end
			vim.schedule(function()
				M.TriliumOpenNote(note_id)
				if vim.api.nvim_buf_is_valid(stub_buf) then
					vim.api.nvim_buf_delete(stub_buf, { force = true })
				end
			end)
		end,
	})
end

function M.TriliumTree(root_id, max_depth)
	local target_id = root_id or current_workspace.noteId
	local tree_dir = cache_dir .. "/tree"

	vim.fn.delete(tree_dir, "rf")
	vim.fn.mkdir(tree_dir, "p")

	vim.notify("Fetching Trilium tree (" .. current_workspace.title .. ")...", vim.log.levels.INFO)
	build_tree_cache(target_id, tree_dir, 1, max_depth or 3)
	setup_tree_stub_autocmds(tree_dir)

	vim.cmd("Neotree filesystem reveal left dir=" .. vim.fn.fnameescape(tree_dir))
end

-- Register Globals & Commands
_G.TriliumWorkspace = M.TriliumWorkspace
_G.TriliumFuzzyFind = M.TriliumFuzzyFind
_G.TriliumSearch = M.TriliumSearch
_G.TriliumOpenNote = M.TriliumOpenNote
_G.TriliumSaveNote = M.TriliumSaveNote
_G.TriliumCreateNote = M.TriliumCreateNote
_G.TriliumTree = M.TriliumTree
_G.TriliumInsertLink = M.TriliumInsertLink
_G.TriliumOmnifunc = M.TriliumOmnifunc
_G.TriliumPathComplete = M.TriliumPathComplete

local function opt_arg(opts)
	return opts.args ~= "" and opts.args or nil
end

vim.api.nvim_create_user_command("TriliumWorkspace", function(opts) M.TriliumWorkspace(opt_arg(opts)) end, { nargs = "?" })
vim.api.nvim_create_user_command("TriliumFuzzyFind", function() M.TriliumFuzzyFind() end, {})
vim.api.nvim_create_user_command("TriliumSearch", function(opts) M.TriliumSearch(opt_arg(opts)) end, { nargs = "?" })
vim.api.nvim_create_user_command("TriliumSave", function() M.TriliumSaveNote() end, {})
vim.api.nvim_create_user_command("TriliumCreate", function(opts) M.TriliumCreateNote(opt_arg(opts)) end, { nargs = "?" })
vim.api.nvim_create_user_command("TriliumNew", function(opts) M.TriliumCreateNote(opt_arg(opts)) end, { nargs = "?" })
vim.api.nvim_create_user_command("TriliumTree", function(opts) M.TriliumTree(opt_arg(opts)) end, { nargs = "?" })
vim.api.nvim_create_user_command("TriliumInsertLink", function() M.TriliumInsertLink() end, {})

-- Keymaps
vim.keymap.set("n", container.trilium.key .. "s", "<cmd>TriliumSearch<cr>", { desc = "[s]earch notes" })
vim.keymap.set("n", container.trilium.key .. "t", "<cmd>TriliumTree<cr>", { desc = "open [t]ree view" })
vim.keymap.set("n", container.trilium.key .. "n", "<cmd>TriliumNew<cr>", { desc = "[n]ew note" })
vim.keymap.set("n", container.trilium.key .. "w", "<cmd>TriliumSave<cr>", { desc = "[w]rite / save note" })
vim.keymap.set("n", container.trilium.key .. "f", "<cmd>TriliumFuzzyFind<cr>", { desc = "[f]uzzy find notes" })
vim.keymap.set("n", container.trilium.key .. "h", "<cmd>TriliumWorkspace<cr>", { desc = "[h]oist / change workspace" })
vim.keymap.set("n", container.trilium.key .. "l", "<cmd>TriliumInsertLink<cr>", { desc = "insert [l]ink to note" })

return M
