local function parse_ghostty_config(output)
	local colors = { palette = {} }
	for line in output:gmatch("[^\r\n]+") do
		local key, value = line:match("^%s*([%w%-]+)%s*=%s*(.-)%s*$")
		if key == "palette" then
			local index, color = value:match("^(%d+)%s*=%s*(#?%x%x%x%x%x%x)$")
			if index then
				colors.palette[tonumber(index)] = color:sub(1, 1) == "#" and color or "#" .. color
			end
		elseif key and (key == "background" or key == "foreground" or key == "selection-background") then
			if value:match("^#?%x%x%x%x%x%x$") then
				colors[key] = value:sub(1, 1) == "#" and value or "#" .. value
			end
		end
	end
	return colors
end

local one_double_dark = {
	background = "#282c34",
	foreground = "#dbdfe5",
	["selection-background"] = "#585b70",
	[0] = "#3d4452", [1] = "#f16372", [2] = "#8cc570", [3] = "#ecbe70",
	[4] = "#3fb1f5", [5] = "#d373e3", [6] = "#17b9c4", [7] = "#dbdfe5",
	[8] = "#525d6f", [9] = "#ff777b", [10] = "#82d882", [11] = "#f5c065",
	[12] = "#6dcaff", [13] = "#ff7bf4", [14] = "#00e5fb", [15] = "#f7f9fc",
}

local one_double_light = {
	background = "#fafafa",
	foreground = "#383a43",
	["selection-background"] = "#454e5e",
	[0] = "#454b58", [1] = "#f74840", [2] = "#25a343", [3] = "#cc8100",
	[4] = "#0087c1", [5] = "#b50da9", [6] = "#009ab7", [7] = "#c5b2b3",
	[8] = "#0e131f", [9] = "#ff3711", [10] = "#00b90e", [11] = "#ec9900",
	[12] = "#1065de", [13] = "#e500d8", [14] = "#00b4dd", [15] = "#ffffff",
}

local function add_fallback_palette(colors)
	for i = 0, 15 do
		colors.palette[i] = colors.palette[i] or one_double_dark[i]
	end
	return colors
end

local function fallback_colors()
	local source = vim.o.background == "light" and one_double_light or one_double_dark
	local colors = {
		background = source.background,
		foreground = source.foreground,
		["selection-background"] = source["selection-background"],
		palette = {},
	}
	colors.palette[0] = source[0]
	for i = 1, 15 do
		colors.palette[i] = source[i]
	end
	return colors
end

local function color_mode(hex)
	local red, green, blue = hex:match("#(%x%x)(%x%x)(%x%x)")
	if not red then
		return nil
	end
	red, green, blue = tonumber(red, 16), tonumber(green, 16), tonumber(blue, 16)
	return (red * 299 + green * 587 + blue * 114) / 1000 > 127 and "light" or "dark"
end

local function match_terminal_mode(colors)
	local terminal_mode = vim.o.background == "light" and "light" or "dark"
	colors = add_fallback_palette(colors)
	if color_mode(colors.background) == terminal_mode then
		return colors
	end
	return fallback_colors()
end

local function get_ghostty_colors()
	if vim.fn.executable("ghostty") == 1 then
		local result = vim.system({ "ghostty", "+show-config" }, { text = true }):wait(1500)
		if result and result.code == 0 then
			local colors = parse_ghostty_config(result.stdout or "")
			if colors.background and colors.foreground then
				return match_terminal_mode(colors)
			end
		end
	end
	return fallback_colors()
end

local function blend(first, second, amount)
	local r1, g1, b1 = first:match("#(%x%x)(%x%x)(%x%x)")
	local r2, g2, b2 = second:match("#(%x%x)(%x%x)(%x%x)")
	if not r1 or not r2 then
		return first
	end
	local function channel(a, b)
		return math.floor(tonumber(a, 16) * (1 - amount) + tonumber(b, 16) * amount + 0.5)
	end
	return string.format("#%02x%02x%02x", channel(r1, r2), channel(g1, g2), channel(b1, b2))
end

local last_signature

local function colors_signature(colors)
	local values = { colors.background or "", colors.foreground or "", colors["selection-background"] or "" }
	for i = 0, 15 do
		values[#values + 1] = colors.palette[i] or ""
	end
	return table.concat(values, ":")
end

local function apply_colorscheme(colors)
	if type(colors) ~= "table" or type(colors.palette) ~= "table" then
		colors = get_ghostty_colors()
	end
	local signature = colors_signature(colors)
	if signature == last_signature and vim.g.colors_name == "ghostty" then
		return
	end
	last_signature = signature
	local palette = colors.palette
	local bg = colors.background or one_double_dark.background
	local fg = colors.foreground or one_double_dark.foreground
	local selection = colors["selection-background"] or palette[8]
	local background = vim.o.background == "light" and "light" or "dark"
	local surface = blend(bg, background == "dark" and palette[7] or palette[8], background == "dark" and 0.08 or 0.06)

	vim.cmd("highlight clear")
	vim.g.colors_name = "ghostty"

	local groups = {
		Normal = { fg = fg, bg = bg },
		NormalNC = { fg = fg, bg = bg },
		NormalFloat = { fg = fg, bg = bg },
		FloatBorder = { fg = palette[8], bg = bg },
		SignColumn = { fg = fg, bg = bg },
		EndOfBuffer = { fg = palette[8], bg = bg },
		CursorLine = { bg = surface },
		ColorColumn = { bg = surface },
		CursorLineNr = { fg = palette[3], bold = true },
		LineNr = { fg = palette[8] },
		Visual = { bg = selection },
		Search = { fg = bg, bg = palette[3] },
		IncSearch = { fg = bg, bg = palette[11], bold = true },
		CurSearch = { fg = bg, bg = palette[11], bold = true },
		MatchParen = { fg = palette[3], bold = true, underline = true },
		Pmenu = { fg = fg, bg = surface },
		PmenuSel = { fg = bg, bg = palette[4], bold = true },
		PmenuSbar = { bg = surface },
		PmenuThumb = { bg = palette[8] },
		StatusLine = { fg = fg, bg = surface },
		StatusLineNC = { fg = palette[8], bg = surface },
		TabLine = { fg = fg, bg = surface },
		TabLineSel = { fg = bg, bg = palette[4], bold = true },
		VertSplit = { fg = palette[8], bg = bg },
		WinSeparator = { fg = palette[8], bg = bg },
		Folded = { fg = palette[6], bg = surface },
		Directory = { fg = palette[4], bold = true },
		Title = { fg = palette[4], bold = true },
		SpecialKey = { fg = palette[8] },
		NonText = { fg = palette[8] },
		Whitespace = { fg = palette[8] },
		Comment = { fg = palette[8], italic = true },
		Constant = { fg = palette[9] },
		String = { fg = palette[2] },
		Character = { fg = palette[2] },
		Number = { fg = palette[3] },
		Boolean = { fg = palette[3] },
		Identifier = { fg = palette[6] },
		Function = { fg = palette[4] },
		Statement = { fg = palette[5] },
		Conditional = { fg = palette[5] },
		Repeat = { fg = palette[5] },
		Operator = { fg = fg },
		Keyword = { fg = palette[5], bold = true },
		PreProc = { fg = palette[6] },
		Type = { fg = palette[3] },
		Special = { fg = palette[6] },
		Error = { fg = palette[1], bold = true },
		Todo = { fg = bg, bg = palette[11], bold = true },
		DiagnosticError = { fg = palette[1] },
		DiagnosticWarn = { fg = palette[3] },
		DiagnosticInfo = { fg = palette[4] },
		DiagnosticHint = { fg = palette[6] },
		DiffAdd = { fg = palette[2] },
		DiffChange = { fg = palette[4] },
		DiffDelete = { fg = palette[1] },
		DiffText = { fg = palette[3], bold = true },
		["@comment"] = { fg = palette[8], italic = true },
		["@constant"] = { fg = palette[9] },
		["@constant.builtin"] = { fg = palette[3] },
		["@string"] = { fg = palette[2] },
		["@string.escape"] = { fg = palette[6], bold = true },
		["@character"] = { fg = palette[2] },
		["@number"] = { fg = palette[3] },
		["@boolean"] = { fg = palette[3] },
		["@variable"] = { fg = fg },
		["@variable.builtin"] = { fg = palette[6], italic = true },
		["@parameter"] = { fg = palette[6] },
		["@property"] = { fg = palette[6] },
		["@function"] = { fg = palette[4] },
		["@function.call"] = { fg = palette[4] },
		["@function.builtin"] = { fg = palette[12] },
		["@method"] = { fg = palette[4] },
		["@keyword"] = { fg = palette[5], bold = true },
		["@keyword.return"] = { fg = palette[5], bold = true },
		["@operator"] = { fg = fg },
		["@type"] = { fg = palette[3] },
		["@type.builtin"] = { fg = palette[3], italic = true },
		["@attribute"] = { fg = palette[11] },
		["@tag"] = { fg = palette[5] },
		["@punctuation"] = { fg = palette[8] },
		["@punctuation.bracket"] = { fg = palette[3], bold = true },
		["@punctuation.delimiter"] = { fg = palette[8] },
		["@markup.heading"] = { fg = palette[4], bold = true },
		["@markup.link"] = { fg = palette[6], underline = true },
		["@markup.strong"] = { fg = palette[3], bold = true },
		["@markup.italic"] = { fg = palette[5], italic = true },
	}

	for group, style in pairs(groups) do
		vim.api.nvim_set_hl(0, group, style)
	end
end

vim.api.nvim_create_autocmd({ "VimEnter", "FocusGained" }, {
	group = vim.api.nvim_create_augroup("GhosttyColorscheme", { clear = true }),
	callback = function()
		apply_colorscheme()
	end,
})

vim.api.nvim_create_autocmd("OptionSet", {
	group = vim.api.nvim_create_augroup("GhosttyBackgroundMode", { clear = true }),
	pattern = "background",
	callback = function()
		vim.schedule(apply_colorscheme)
	end,
})

vim.api.nvim_create_autocmd("TermResponse", {
	group = vim.api.nvim_create_augroup("GhosttyBackgroundResponse", { clear = true }),
	callback = function(event)
		if event.data.sequence:match("^\027%]11;") then
			vim.schedule(apply_colorscheme)
		end
	end,
})

local poll_timer = vim.uv.new_timer()

local function poll_terminal_background()
	if #vim.api.nvim_list_uis() == 0 then
		return
	end
	-- Query the active terminal instance. A separate Ghostty CLI process can
	-- resolve the desktop default instead of a runtime appearance override.
	vim.api.nvim_ui_send("\027]11;?\007")
end

vim.api.nvim_create_autocmd("VimEnter", {
	group = vim.api.nvim_create_augroup("GhosttyColorschemeWatch", { clear = true }),
	callback = function()
		if #vim.api.nvim_list_uis() > 0 then
			poll_timer:start(1000, 1000, vim.schedule_wrap(poll_terminal_background))
		end
	end,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
	group = vim.api.nvim_create_augroup("GhosttyColorschemeWatchCleanup", { clear = true }),
	callback = function()
		if not poll_timer:is_closing() then
			poll_timer:stop()
			poll_timer:close()
		end
	end,
})

return apply_colorscheme
