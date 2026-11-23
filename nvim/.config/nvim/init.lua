vim.cmd("filetype plugin indent on")

vim.g.search_root = vim.fn.getcwd(-1, -1)
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3
vim.g.netrw_winsize = -25

require("config.options")
require("config.keymaps")
require("config.treesitter")
vim.cmd.colorscheme("ghostty")
require("config.autocmds")
