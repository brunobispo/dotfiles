return {
	"lewis6991/gitsigns.nvim",
	event = { "BufReadPre", "BufNewFile" },
	opts = {
		on_attach = function(bufnr)
			local gs = require("gitsigns")
			local function map(mode, l, r, desc)
				vim.keymap.set(mode, l, r, { buffer = bufnr, desc = desc })
			end
			-- navigate hunks
			map("n", "]h", gs.next_hunk, "Next git hunk")
			map("n", "[h", gs.prev_hunk, "Prev git hunk")
			-- stage / reset / preview
			map("n", "<leader>hs", gs.stage_hunk, "Stage hunk")
			map("n", "<leader>hr", gs.reset_hunk, "Reset hunk")
			map("n", "<leader>hp", gs.preview_hunk, "Preview hunk")
			map("n", "<leader>hb", gs.blame_line, "Blame line")
			map("n", "<leader>hd", gs.diffthis, "Diff this")
		end,
	},
}
