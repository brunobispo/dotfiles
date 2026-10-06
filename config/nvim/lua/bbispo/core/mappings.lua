vim.g.mapleader = ","
vim.g.maplocalleader = ","

-- copy current path to clipboard
vim.keymap.set("n", "<leader>cp", ':let @+ = expand("%")<cr>', { noremap = true })

-- copy visual selection as a Claude Code @-reference (e.g. "@path/to/file.lua L10-20")
-- Routed through ":<C-u>" rather than a raw visual-mode callback: pressing ":" from
-- Visual mode is what makes Vim reliably set '< and '> before the command runs. A
-- Lua callback bound directly to the visual mapping isn't guaranteed to see the marks
-- updated yet, which intermittently produced "L0" (an unset/stale start mark).
_G.__bbispo_copy_claude_ref = function()
	local start_line = vim.fn.line("'<")
	local end_line = vim.fn.line("'>")
	local path = vim.fn.expand("%")
	local ref
	if start_line == end_line then
		ref = string.format("@%s L%d", path, start_line)
	else
		ref = string.format("@%s L%d-%d", path, start_line, end_line)
	end
	vim.fn.setreg("+", ref)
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
