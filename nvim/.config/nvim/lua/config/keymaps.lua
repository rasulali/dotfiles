-- Options for mappings
local opts = { noremap = true, silent = true }
local opts_expr = { noremap = true, silent = true, expr = true }

-- Shorten the functions' name
local map = vim.keymap.set

-- Remap space as leader key
map("", "<Space>", "<Nop>", opts)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Move the line
map("n", "<A-j>", ":m .+1<CR>", opts)
map("n", "<A-k>", ":m .-2<CR>", opts)

-- Duplicate the line
map("n", "<A-y>", ":t .<CR>", opts)

-- Toggle Neovim's built-in file explorer sidebar.
map("n", "<A-n>", function()
	require("config.explorer").toggle()
end, { silent = true, desc = "Toggle File Explorer" })

-- Insert empty line(s)
map("n", "<leader>o", "'m`' . v:count1 . 'o<Esc>``'", opts_expr)
map("n", "<leader>O", "'m`' . v:count1 . 'O<Esc>``'", opts_expr)

-- Move between Neovim splits and tmux panes with the same keys.
local function navigate(direction, tmux_direction)
	local current = vim.api.nvim_get_current_win()
	vim.cmd.wincmd(direction)
	if vim.api.nvim_get_current_win() == current and vim.env.TMUX then
		vim.system({ "tmux", "select-pane", "-" .. tmux_direction }, { text = true })
	end
end

map("n", "<C-h>", function()
	navigate("h", "L")
end, opts)
map("n", "<C-j>", function()
	navigate("j", "D")
end, opts)
map("n", "<C-k>", function()
	navigate("k", "U")
end, opts)
map("n", "<C-l>", function()
	navigate("l", "R")
end, opts)

-- Resize with arrows
map("n", "<C-Up>", ":resize -2<CR>", opts)
map("n", "<C-Down>", ":resize +2<CR>", opts)
map("n", "<C-Left>", ":vertical resize -2<CR>", opts)
map("n", "<C-Right>", ":vertical resize +2<CR>", opts)

-- Easily copy, cut, paste from system clipboard
map({ "n", "v" }, "<C-y>", [["+y]], opts)
map({ "n", "v" }, "<C-x>", [["+x]], opts)
map("", "<C-p>", [["+p]], opts)

-- Navigate between buffers
map("n", "<leader><Tab>", ":bnext<CR>", opts)
map("n", "<leader><S-Tab>", ":bprev<CR>", opts)

-- Close buffers easily
map("n", "<leader>x", ":bd<CR>", opts)

-- Save the current buffer
map("n", "<leader>w", ":w<CR>", opts)

map("n", "<leader>ff", function()
	require("config.picker").find_files()
end, { noremap = true, silent = true, desc = "Find Files" })
map("n", "<leader>fg", function()
	require("config.picker").git_files()
end, { noremap = true, silent = true, desc = "Find Git Files" })
map("n", "<leader>fh", function()
	require("config.picker").recent_files()
end, { noremap = true, silent = true, desc = "Recent Files" })
map("n", "<leader>gg", function()
	require("config.picker").grep()
end, { noremap = true, silent = true, desc = "Live Grep" })

-- Execute the current buffer if possible
map("n", "<leader>!", ":!./%<CR>", opts)

-- Shell like navigation in command mode
map("c", "<C-a>", "<Home>", opts)
map("c", "<C-e>", "<End>", opts)

-- Toggle text wrap
map("n", "<leader>s", ":set wrap!<CR>", opts)

-- Better escape key for terminal mode
map("t", "<Esc><Esc>", "<C-\\><C-n>", opts)

-- Stay in indent mode
map("v", "<", "<gv", opts)
map("v", ">", ">gv", opts)

-- Unset increment number shortcut
map("n", "<C-a>", "<Nop>", opts)
