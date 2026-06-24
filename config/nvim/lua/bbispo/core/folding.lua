-- Fold the imports block at the top of a file by default.
-- Folding uses treesitter (foldmethod=expr, see core/general.lua), so the import
-- block is already a foldable region per the language's folds.scm. This module
-- just *closes* that fold on open; everything else (methods, classes) stays open
-- and foldable on demand (foldlevelstart=99).
--
-- We use treesitter queries per filetype to locate the import block's start line,
-- then close the fold there.
--
-- Fold open/closed state is per-window in Neovim, so we track it with a
-- window-local flag and re-close for each new window showing the buffer
-- (e.g. when opening from a Telescope picker, the buffer was already loaded
-- by the previewer but the new main window has its import fold open).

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

-- Treesitter folds (foldmethod=expr) are populated asynchronously: on first
-- open the fold cache may be empty when we run, so :foldclose finds no fold.
-- Retry a few times until the import fold actually closes (it's already warm
-- on :e, which is why that case worked).
local MAX_ATTEMPTS = 20
local RETRY_MS = 30

local function close_import_fold(bufnr, winid, attempt)
	if not vim.api.nvim_buf_is_valid(bufnr) or not vim.api.nvim_win_is_valid(winid) then
		return
	end
	if vim.w[winid].bbispo_imports_folded then
		return
	end
	if vim.fn.bufwinid(bufnr) ~= winid then
		return
	end

	local first_line = find_import_range(bufnr)
	local closed = false
	if first_line then
		local lnum = first_line + 1
		vim.api.nvim_win_call(winid, function()
			-- :foldclose doesn't move the cursor, so no save/restore needed.
			pcall(vim.cmd, string.format("%dfoldclose", lnum))
			closed = vim.fn.foldclosed(lnum) == lnum
		end)
	end

	if closed then
		vim.w[winid].bbispo_imports_folded = true
	elseif attempt < MAX_ATTEMPTS then
		vim.defer_fn(function()
			close_import_fold(bufnr, winid, attempt + 1)
		end, RETRY_MS)
	end
end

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
			-- Per-window flag: fold state is window-local, so close once per window.
			if vim.w[winid].bbispo_imports_folded then
				return
			end

			close_import_fold(bufnr, winid, 1)
		end)
	end,
})
