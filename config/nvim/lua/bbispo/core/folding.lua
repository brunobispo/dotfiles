-- Fold the imports block at the top of a file by default.
-- Uses treesitter to locate import nodes per filetype, then creates a
-- manual fold spanning the first to last import and closes it.
--
-- Manual folds are per-window in Neovim, so we track the fold state with
-- a window-local flag and re-fold for each new window showing the buffer
-- (e.g. when opening from a Telescope picker, the buffer was already loaded
-- by the previewer but the new main window has no fold yet).

local query_by_lang = {
	python = "[(import_statement) (import_from_statement)] @import",
	javascript = "(import_statement) @import",
	typescript = "(import_statement) @import",
	tsx = "(import_statement) @import",
	kotlin = "(import_list) @import",
	java = "(import_declaration) @import",
	go = "(import_declaration) @import",
	rust = "(use_declaration) @import",
	c = "(preproc_include) @import",
	cpp = "(preproc_include) @import",
}

local function find_import_range(bufnr)
	local ok, parser = pcall(vim.treesitter.get_parser, bufnr)
	if not ok or not parser then
		return nil
	end

	local lang = parser:lang()
	local query_str = query_by_lang[lang]
	if not query_str then
		return nil
	end

	local tree = parser:parse()[1]
	if not tree then
		return nil
	end

	local ok_q, query = pcall(vim.treesitter.query.parse, lang, query_str)
	if not ok_q then
		return nil
	end

	local first_line, last_line
	for _, node in query:iter_captures(tree:root(), bufnr) do
		local sr, _, er, ec = node:range()
		-- range() returns end-exclusive; subtract a line if end col is 0
		if ec == 0 then
			er = er - 1
		end
		if not first_line or sr < first_line then
			first_line = sr
		end
		if not last_line or er > last_line then
			last_line = er
		end
	end

	if not first_line or not last_line or last_line <= first_line then
		return nil
	end
	return first_line, last_line
end

local group = vim.api.nvim_create_augroup("BbispoFoldImports", { clear = true })

vim.api.nvim_create_autocmd({ "BufWinEnter", "BufNewFile" }, {
	group = group,
	callback = function(args)
		local bufnr = args.buf

		vim.schedule(function()
			if not vim.api.nvim_buf_is_valid(bufnr) then
				return
			end
			local winid = vim.fn.bufwinid(bufnr)
			if winid == -1 or not vim.api.nvim_win_is_valid(winid) then
				return
			end
			-- Skip floating windows (e.g. Telescope previewer) — fold there flickers
			-- on every keystroke as the previewer rebinds buffers.
			local cfg = vim.api.nvim_win_get_config(winid)
			if cfg.relative ~= nil and cfg.relative ~= "" then
				return
			end
			-- Per-window flag: manual folds are window-local, so fold once per window.
			if vim.w[winid].bbispo_imports_folded then
				return
			end

			local first_line, last_line = find_import_range(bufnr)
			if not first_line then
				return
			end

			vim.api.nvim_win_call(winid, function()
				local saved = vim.api.nvim_win_get_cursor(winid)
				local ok_fold = pcall(vim.cmd, string.format("%d,%dfold", first_line + 1, last_line + 1))
				pcall(vim.api.nvim_win_set_cursor, winid, saved)
				if ok_fold then
					vim.w[winid].bbispo_imports_folded = true
				end
			end)
		end)
	end,
})
