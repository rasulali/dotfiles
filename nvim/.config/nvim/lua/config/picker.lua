local M = {}

local root = vim.g.search_root or vim.fn.getcwd(-1, -1)
local ignored_directories = {
	[".git"] = true,
	["node_modules"] = true,
	["vendor"] = true,
	["dist"] = true,
	["build"] = true,
	["target"] = true,
	[".next"] = true,
	[".nuxt"] = true,
	[".venv"] = true,
	["venv"] = true,
	["__pycache__"] = true,
	["coverage"] = true,
	[".terraform"] = true,
}
local ignore_globs = {
	"!.git/**",
	"!**/node_modules/**",
	"!**/vendor/**",
	"!**/dist/**",
	"!**/build/**",
	"!**/target/**",
	"!**/.next/**",
	"!**/.nuxt/**",
	"!**/.venv/**",
	"!**/venv/**",
	"!**/__pycache__/**",
	"!**/coverage/**",
	"!**/.terraform/**",
}

local function notify_missing(program)
	vim.notify(("Fuzzy picker requires '%s', but it is not installed or not on PATH."):format(program), vim.log.levels.ERROR, {
		title = "Search",
	})
end

local function executable(program)
	if vim.fn.executable(program) == 1 then
		return true
	end
	notify_missing(program)
	return false
end

local function command_with_ignores(command)
	local end_of_options = #command + 1
	for index, arg in ipairs(command) do
		if arg == "--" then
			end_of_options = index
			break
		end
	end
	local globs = {}
	for _, glob in ipairs(ignore_globs) do
		table.insert(globs, "--glob")
		table.insert(globs, glob)
	end
	for index = #globs, 1, -1 do
		table.insert(command, end_of_options, globs[index])
	end
	return command
end

local function fuzzy_score(text, query)
	local lower_text, lower_query = text:lower(), query:lower()
	local query_index, score, previous = 1, 0, 0
	for index = 1, #lower_text do
		if lower_text:sub(index, index) == lower_query:sub(query_index, query_index) then
			local boundary = index == 1 or text:sub(index - 1, index - 1):match("[/_.%-]") ~= nil
			score = score + 10 + (boundary and 8 or 0) + (previous == index - 1 and 7 or 0)
			previous = index
			query_index = query_index + 1
			if query_index > #lower_query then
				return score - (#lower_text - #lower_query) * 0.01
			end
		end
	end
	return nil
end

local function contains_hidden_component(path)
	for component in path:gmatch("[^/]+") do
		if component:sub(1, 1) == "." then
			return true
		end
	end
	return false
end

local function contains_ignored_directory(path)
	for component in path:gmatch("[^/]+") do
		if ignored_directories[component] then
			return true
		end
	end
	return false
end

local function close_picker(state)
	if state.closed then
		return
	end
	state.closed = true
	local current_win = vim.api.nvim_get_current_win()
	if current_win == state.input_win or current_win == state.results_win then
		vim.cmd.stopinsert()
	end
	if state.process then
		pcall(function()
			state.process:kill(15)
		end)
	end
	for _, win in ipairs({ state.input_win, state.results_win }) do
		if win and vim.api.nvim_win_is_valid(win) then
			vim.api.nvim_win_close(win, true)
		end
	end
	for _, buf in ipairs({ state.input_buf, state.results_buf }) do
		if buf and vim.api.nvim_buf_is_valid(buf) then
			vim.api.nvim_buf_delete(buf, { force = true })
		end
	end
end

local function set_results(state, entries)
	if state.closed or not vim.api.nvim_buf_is_valid(state.results_buf) then
		return
	end
	state.entries = entries
	local lines = {}
	for _, entry in ipairs(entries) do
		table.insert(lines, entry.display)
	end
	if #lines == 0 then
		lines[1] = state.query == "" and "Type to search" or "No matches"
	end
	vim.bo[state.results_buf].modifiable = true
	vim.api.nvim_buf_set_lines(state.results_buf, 0, -1, false, lines)
	vim.bo[state.results_buf].modifiable = false
	if state.results_win and vim.api.nvim_win_is_valid(state.results_win) then
		vim.api.nvim_win_set_cursor(state.results_win, { 1, 0 })
	end
end

local function select_entry(state)
	local row = vim.api.nvim_win_get_cursor(state.results_win)[1]
	local entry = state.entries[row]
	if not entry then
		return
	end
	close_picker(state)
	local path = entry.path
	local full_path = path:sub(1, 1) == "/" and path or (root .. "/" .. path)
	vim.cmd("edit " .. vim.fn.fnameescape(full_path))
	if entry.line then
		vim.api.nvim_win_set_cursor(0, { entry.line, math.max((entry.column or 1) - 1, 0) })
	end
end

local function move_selection(state, delta)
	if not state.results_win or not vim.api.nvim_win_is_valid(state.results_win) or #state.entries == 0 then
		return
	end
	local row = vim.api.nvim_win_get_cursor(state.results_win)[1]
	row = math.max(1, math.min(#state.entries, row + delta))
	vim.api.nvim_win_set_cursor(state.results_win, { row, 0 })
end

local function create_picker(title)
	local width = math.max(40, math.floor(vim.o.columns * 0.78))
	local height = math.max(8, math.floor(vim.o.lines * 0.68))
	local row = math.floor((vim.o.lines - height) / 2 - 1)
	local col = math.floor((vim.o.columns - width) / 2)
	local input_buf = vim.api.nvim_create_buf(false, true)
	local results_buf = vim.api.nvim_create_buf(false, true)
	local common = {
		relative = "editor",
		width = width,
		style = "minimal",
		border = "rounded",
	}
	local input_win = vim.api.nvim_open_win(input_buf, true, vim.tbl_extend("force", common, {
		row = row,
		col = col,
		height = 1,
		border = { "╭", "─", "┬", "│", "┘", "─", "┴", "│" },
		title = " " .. title .. " | hidden: off ",
		title_pos = "center",
	}))
	local results_win = vim.api.nvim_open_win(results_buf, false, vim.tbl_extend("force", common, {
		row = row + 2,
		col = col,
		height = height - 1,
		border = { "├", "─", "╮", "│", "╯", "─", "╰", "│" },
	}))
	vim.bo[input_buf].buftype = "nofile"
	vim.bo[input_buf].bufhidden = "wipe"
	vim.bo[input_buf].swapfile = false
	vim.api.nvim_buf_set_lines(input_buf, 0, -1, false, { "" })
	vim.bo[results_buf].modifiable = false
	vim.wo[input_win].cursorline = false
	vim.wo[results_win].cursorline = true
	local state = {
		input_buf = input_buf,
		input_win = input_win,
		results_buf = results_buf,
		results_win = results_win,
		entries = {},
		query = "",
		last_query = nil,
		base_title = title,
		show_hidden = false,
		closed = false,
	}
	local function toggle_hidden()
		state.show_hidden = not state.show_hidden
		if state.input_win and vim.api.nvim_win_is_valid(state.input_win) then
			local visibility = state.show_hidden and "on" or "off"
			vim.api.nvim_win_set_config(state.input_win, {
				title = " " .. state.base_title .. " | hidden: " .. visibility .. " ",
			})
		end
		if state.on_query then
			state.on_query(state.query)
		end
	end
	local function key(mode, lhs, rhs)
		vim.keymap.set(mode, lhs, rhs, { buffer = input_buf, silent = true, nowait = true })
	end
	local function cancel()
		close_picker(state)
	end
	key({ "i", "n" }, "<Esc>", cancel)
	key("i", "<C-c>", cancel)
	vim.keymap.set({ "i", "n" }, "<Esc>", cancel, { buffer = results_buf, silent = true, nowait = true })
	key("i", "<CR>", function()
		select_entry(state)
	end)
	key({ "i", "n" }, "<C-j>", function()
		move_selection(state, 1)
	end)
	key({ "i", "n" }, "<C-k>", function()
		move_selection(state, -1)
	end)
	key({ "i", "n" }, "<Down>", function()
		move_selection(state, 1)
	end)
	key({ "i", "n" }, "<Up>", function()
		move_selection(state, -1)
	end)
	key({ "i", "n" }, "<C-n>", function()
		move_selection(state, 1)
	end)
	key({ "i", "n" }, "<C-p>", function()
		move_selection(state, -1)
	end)
	key({ "i", "n" }, "<M-.>", toggle_hidden)
	key("n", "<CR>", function()
		select_entry(state)
	end)
	key("n", "j", function()
		move_selection(state, 1)
	end)
	key("n", "k", function()
		move_selection(state, -1)
	end)
	vim.api.nvim_buf_attach(input_buf, false, {
		on_lines = function()
			vim.schedule(function()
				if state.closed or not vim.api.nvim_buf_is_valid(input_buf) then
					return
				end
				local line = vim.api.nvim_buf_get_lines(input_buf, 0, 1, false)[1] or ""
				if line == state.last_query then
					return
				end
				state.last_query = line
				state.query = line
				if state.on_query then
					state.on_query(line)
				end
			end)
		end,
	})
	vim.cmd.startinsert()
	return state
end

local function pick_files(mode)
	if mode ~= "git" and not executable("rg") then
		return
	end
	if mode == "git" and not executable("git") then
		return
	end
	local state = create_picker(mode == "git" and "Git Files" or "Find Files")
	local command
	if mode == "git" then
		command = { "git", "ls-files", "--cached", "-z" }
	else
		command = command_with_ignores({ "rg", "--files", "--hidden", "--color", "never" })
	end
	state.on_query = function(query)
		local entries = {}
		for _, path in ipairs(state.files or {}) do
			local visible = state.show_hidden or not contains_hidden_component(path)
			local score = query == "" and 0 or fuzzy_score(path, query)
			if visible and score then
				table.insert(entries, { path = path, display = path, score = score })
			end
		end
		table.sort(entries, function(a, b)
			if a.score == b.score then
				return a.path < b.path
			end
			return a.score > b.score
		end)
		set_results(state, entries)
	end
	vim.system(command, { cwd = root, text = true }, function(result)
		vim.schedule(function()
			if state.closed then
				return
			end
			if result.code ~= 0 and mode == "git" then
				close_picker(state)
				vim.notify("Git file search must be run inside a Git repository.", vim.log.levels.ERROR, { title = "Search" })
				return
			end
			if result.code > 1 then
				close_picker(state)
				vim.notify((result.stderr or "File search failed."):gsub("%s+$", ""), vim.log.levels.ERROR, { title = "Search" })
				return
			end
			state.files = {}
			local pattern = mode == "git" and "[^%z]+" or "[^\r\n]+"
			for path in (result.stdout or ""):gmatch(pattern) do
				path = path:gsub("^%./", "")
				local exists = mode ~= "git" or vim.uv.fs_stat(root .. "/" .. path) ~= nil
				if exists and not contains_ignored_directory(path) then
					table.insert(state.files, path)
				end
			end
			state.on_query(state.query)
		end)
	end)
end

local function pick_recent_files()
	local state = create_picker("Recent Files")
	state.files = {}
	local seen = {}
	for _, old_path in ipairs(vim.v.oldfiles or {}) do
		local path = vim.fn.fnamemodify(old_path, ":p")
		local stat = vim.uv.fs_stat(path)
		if stat and stat.type == "file" and not seen[path] and not contains_ignored_directory(path) then
			seen[path] = true
			table.insert(state.files, {
				path = path,
				display = vim.fn.fnamemodify(path, ":~:."),
				index = #state.files + 1,
			})
		end
	end
	state.on_query = function(query)
		local entries = {}
		for _, file in ipairs(state.files) do
			local visible = state.show_hidden or not contains_hidden_component(file.path)
			local score = query == "" and 0 or fuzzy_score(file.display, query)
			if visible and score then
				table.insert(entries, {
					path = file.path,
					display = file.display,
					score = score,
					index = file.index,
				})
			end
		end
		table.sort(entries, function(a, b)
			if a.score == b.score then
				return a.index < b.index
			end
			return a.score > b.score
		end)
		set_results(state, entries)
	end
	state.on_query("")
end

local function live_grep()
	if not executable("rg") then
		return
	end
	local state = create_picker("Grep")
	local generation = 0
	state.on_query = function(query)
		generation = generation + 1
		local this_generation = generation
		if state.process then
			pcall(function()
				state.process:kill(15)
			end)
		end
		if query == "" then
			set_results(state, {})
			return
		end
		local args = {
			"rg",
			"--line-number",
			"--column",
			"--color",
			"never",
			"--smart-case",
			"--no-heading",
			"--",
			query,
			".",
		}
		if state.show_hidden then
			table.insert(args, 2, "--hidden")
		end
		local command = command_with_ignores(args)
		state.process = vim.system(command, { cwd = root, text = true }, function(result)
			vim.schedule(function()
				if state.closed or this_generation ~= generation then
					return
				end
				if result.code > 1 then
					vim.notify((result.stderr or "Content search failed."):gsub("%s+$", ""), vim.log.levels.ERROR, { title = "Search" })
					set_results(state, {})
					return
				end
				local entries = {}
				for line in (result.stdout or ""):gmatch("[^\r\n]+") do
					local path, row, column, content = line:match("^(.-):(%d+):(%d+):(.*)$")
					if path then
						table.insert(entries, {
							path = path,
							line = tonumber(row),
							column = tonumber(column),
							display = ("%s:%s:%s: %s"):format(path, row, column, content),
						})
					end
				end
				set_results(state, entries)
			end)
		end)
	end
end

function M.find_files()
	pick_files("all")
end

function M.git_files()
	pick_files("git")
end

function M.recent_files()
	pick_recent_files()
end

function M.grep()
	live_grep()
end

return M
