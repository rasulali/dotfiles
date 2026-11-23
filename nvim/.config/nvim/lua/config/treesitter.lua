local function start_treesitter(bufnr)
	if not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end

	-- Neovim loads an installed parser and its built-in highlight queries here.
	-- A missing parser is expected for filetypes without a system parser package.
	pcall(vim.treesitter.start, bufnr)
end

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("NativeTreesitter", { clear = true }),
	callback = function(event)
		start_treesitter(event.buf)
	end,
})

-- The native fold expression reports no fold when a buffer has no parser.
_G.NativeTreesitterFoldexpr = function()
	local ok, fold = pcall(vim.treesitter.foldexpr)
	return ok and fold or 0
end

if vim.bo.filetype ~= "" then
	start_treesitter(0)
end
