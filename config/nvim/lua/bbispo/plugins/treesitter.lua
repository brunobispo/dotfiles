return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		require("nvim-treesitter").install({
			"c",
			"lua",
			"vim",
			"vimdoc",
			"query",
			"css",
			"html",
			"tsx",
			"typescript",
			"graphql",
			"kotlin",
			"starlark",
			"markdown",
			"markdown_inline",
		})

		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("TreesitterHighlight", { clear = true }),
			callback = function(args)
				if vim.bo[args.buf].filetype ~= "kotlin" then
					pcall(vim.treesitter.start, args.buf)
				end
			end,
		})
	end,
}
