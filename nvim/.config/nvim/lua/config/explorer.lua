local M = {}
local fs = vim.fs
local uv = vim.uv
local clipboard

local function warn(message)
	vim.notify(message, vim.log.levels.WARN)
end

local decorations = { ["*"] = "file", ["@"] = "link", ["="] = "socket", ["|"] = "fifo" }

local function entry_path(parent, line)
	if vim.endswith(line, "/") and not line:find("\t --> ", 1, true) then
		return fs.joinpath(parent, line:sub(1, -2))
	end
	local name = line:match("^(.-@)\t %-%-> ") or line
	if name == "" or name:find("/", 1, true) then
		return
	end
	local path = fs.joinpath(parent, name)
	local suffix = name:sub(-1)
	if decorations[suffix] then
		local plain = path:sub(1, -2)
		local stat = uv.fs_lstat(plain)
		if stat and stat.type == decorations[suffix] and (suffix ~= "*" or vim.fn.executable(plain) == 1) then
			if uv.fs_lstat(path) then
				warn("Ambiguous netrw entry: " .. name)
				return
			end
			return plain
		end
	end
	return path
end

-- Walk the displayed tree so nested entries are relative to their actual parent.
local function tree_entry(row, first)
	local root = vim.w.netrw_treetop
	if row == first then
		return fs.dirname(root), true -- ../
	elseif row == first + 1 then
		return root, true
	end

	local indent = vim.fn["netrw#Expose"]("treedepthstring")
	local parents = { root }
	local lines = vim.api.nvim_buf_get_lines(0, first + 1, row, false)
	for i, line in ipairs(lines) do
		local depth = 0
		while depth < #parents and vim.startswith(line, indent) do
			depth = depth + 1
			line = line:sub(#indent + 1)
		end
		local parent = parents[depth]
		if i == #lines then
			if parent then
				return entry_path(parent, line)
			end
			return
		end
		for j = #parents, depth + 1, -1 do
			parents[j] = nil
		end
		if parent and vim.endswith(line, "/") and not line:find("\t --> ", 1, true) then
			parents[depth + 1] = fs.joinpath(parent, line:sub(1, -2))
		end
	end
end

local function selected(destination)
	local first = vim.w.netrw_bannercnt or 1
	local row = vim.fn.line(".")
	if row < first then
		return
	end
	local path, navigation
	if vim.w.netrw_liststyle == 3 then
		path, navigation = tree_entry(row, first)
	elseif vim.w.netrw_liststyle == 0 then
		local line = vim.api.nvim_get_current_line()
		navigation = line == "./" or line == "../"
		path = entry_path(vim.b.netrw_curdir, line)
	else
		local name = vim.fn["netrw#Call"]("NetrwGetWord")
		if name == "" then
			return
		end
		navigation = name == "./" or name == "../"
		path = fs.joinpath(vim.b.netrw_curdir, name):gsub("/$", "")
	end
	if not path then
		return
	elseif navigation and not destination then
		return warn("Select a file or directory inside the listing")
	elseif not uv.fs_lstat(path) then
		return warn("Entry no longer exists: " .. path)
	end
	return path
end

local function refresh()
	vim.fn["netrw#Call"]("NetrwRefresh", 1, vim.w.netrw_treetop or vim.b.netrw_curdir)
end

local function mark(action)
	local path = selected()
	if path then
		clipboard = { action = action, path = path }
		vim.notify(action .. ": " .. path)
	end
end

local function run(args)
	local result = vim.system(args, { text = true }):wait()
	if result.code ~= 0 then
		warn(vim.trim(result.stderr))
	end
	return result.code == 0
end

local function transfer(source, target, copy)
	if uv.fs_lstat(target) then
		return warn("Destination already exists: " .. target)
	end
	local parent = fs.dirname(target)
	local real_parent = uv.fs_realpath(parent)
	local stat = uv.fs_lstat(source)
	if not real_parent or not stat then
		return warn("Source or destination directory no longer exists")
	end
	if stat.type == "directory" then
		local real_source = uv.fs_realpath(source)
		if real_parent == real_source or vim.startswith(real_parent, real_source .. "/") then
			return warn("Choose a destination outside the source directory")
		end
	end

	-- Stage copies on the destination filesystem so a failed copy leaves no partial entry.
	local stage
	if copy then
		local err
		stage, err = uv.fs_mkdtemp(fs.joinpath(parent, ".nvim-copy-XXXXXX"))
		if not stage then
			return warn(err)
		end
		local staged = fs.joinpath(stage, "entry")
		if not run({ "cp", "-a", "--", source, staged }) then
			vim.fn.delete(stage, "rf")
			return
		end
		source = staged
	end
	local moved = run({ "mv", "-T", "--update=none-fail", "--", source, target })
	if stage then
		vim.fn.delete(stage, "rf")
	end
	if moved then
		refresh()
	end
	return moved
end

local function valid_name(name)
	return name ~= "" and name ~= "." and name ~= ".." and not name:find("/", 1, true)
end

local function paste()
	if not clipboard then
		return warn("Use c or x to select an entry first")
	end
	local path = selected(true)
	if not path then
		return
	end
	local parent = vim.fn.isdirectory(path) == 1 and path or fs.dirname(path)
	local name = fs.basename(clipboard.path)
	local copy = clipboard.action == "Copy"
	if copy and uv.fs_lstat(fs.joinpath(parent, name)) then
		name = vim.fn.input("Copy as: ", name)
		if not valid_name(name) then
			return
		end
	end
	if transfer(clipboard.path, fs.joinpath(parent, name), copy) and not copy then
		clipboard = nil
	end
end

local function rename(full_path)
	local path = selected()
	if not path then
		return
	end
	local target
	if full_path then
		target = vim.fn.input("Move to: ", path, "file")
		if target == "" then
			return
		elseif not vim.startswith(target, "/") then
			return warn("Enter an absolute destination path")
		end
	else
		local name = vim.fn.input("Rename to: ", fs.basename(path))
		if not valid_name(name) then
			return
		end
		target = fs.joinpath(fs.dirname(path), name)
	end
	if target ~= path then
		transfer(path, target, false)
	end
end

local function remove()
	local path = selected()
	if path and vim.fn.confirm("Delete " .. path .. "?", "&Delete\n&Cancel", 2) == 1 then
		if vim.fn.delete(path, "rf") == 0 then
			refresh()
		else
			warn("Could not delete " .. path)
		end
	end
end

local function attach()
	if not vim.startswith(vim.b.netrw_curdir or "", "/") then
		return
	end
	local function map(key, action, desc)
		vim.keymap.set("n", key, action, { buffer = true, nowait = true, silent = true, desc = desc })
	end
	map("c", function() mark("Copy") end, "Copy entry")
	map("x", function() mark("Cut") end, "Cut entry")
	map("p", paste, "Paste entry")
	map("r", function() rename(false) end, "Rename entry")
	map("u", function() rename(true) end, "Move entry by path")
	map("d", remove, "Delete entry")
	map("<Del>", remove, "Delete entry")
end

-- netrw reinstalls its own mappings whenever it renders a directory.
vim.api.nvim_create_autocmd("FileType", {
	pattern = "netrw",
	callback = function()
		if vim.w.file_manager_sidebar then
			attach()
		end
	end,
})

function M.toggle()
	vim.cmd("Lexplore!")
	if vim.t.netrw_lexbufnr == vim.api.nvim_get_current_buf() then
		vim.w.file_manager_sidebar = true
		attach()
	end
end

return M
