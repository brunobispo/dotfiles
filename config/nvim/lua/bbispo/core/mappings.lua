vim.g.mapleader = ","
vim.g.maplocalleader = ","

-- copy current path to clipboard
vim.keymap.set("n", "<leader>cp", ':let @+ = expand("%")<cr>', { noremap = true })

local function copy_claude_ref(start_line, end_line)
	local bufnr = vim.api.nvim_get_current_buf()
	local path = vim.fn.expand("%")
	local codediff = package.loaded["codediff"]
	local session = codediff and codediff.get_session()
	if session then
		if session.modified.bufnr == bufnr then
			path = session.modified.path
		elseif session.original.bufnr == bufnr then
			path = session.original.path
		elseif session.explorer and session.explorer.bufnr == bufnr then
			vim.notify("Focus the CodeDiff file pane to copy a line reference", vim.log.levels.WARN)
			return
		end
	end
	if path and vim.startswith(path, "codediff://") then
		local revision = require("codediff").parse_url(vim.api.nvim_buf_get_name(bufnr))
		path = revision and revision.path
	end
	if not path or path == "" then
		vim.notify("Open a file to copy a line reference", vim.log.levels.WARN)
		return
	end
	local ref
	if start_line == end_line then
		ref = string.format("@%s L%d", path, start_line)
	else
		ref = string.format("@%s L%d-%d", path, start_line, end_line)
	end
	vim.fn.setreg("+", ref)
end
vim.keymap.set("n", "<leader>cc", function()
	local line = vim.fn.line(".")
	copy_claude_ref(line, line)
end, { desc = "Copy current line as Claude Code @-ref" })

-- Entering command-line mode sets the visual marks before reading the selection.
_G.__bbispo_copy_claude_ref = function()
	copy_claude_ref(vim.fn.line("'<"), vim.fn.line("'>"))
end
vim.keymap.set(
	"v",
	"<leader>cc",
	":<C-u>lua __bbispo_copy_claude_ref()<CR>",
	{ noremap = true, silent = true, desc = "Copy selection as Claude Code @-ref" }
)

-- remap escape to jk
vim.keymap.set("i", "jk", "<esc>", { noremap = true })
vim.keymap.set("i", "<esc>", "<nop>", { noremap = true })

-- clean search highlights
vim.keymap.set("n", "<leader>/", ":nohlsearch<cr>", { noremap = true })

-- reload nvim config
vim.keymap.set("n", "<leader>rv", function()
	vim.cmd("luafile $MYVIMRC")
	print("Nvim config reloaded!")
end, { noremap = true, desc = "Reload nvim config" })
