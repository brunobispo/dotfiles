return {
	"nvim-treesitter/nvim-treesitter",
	lazy = false,
	build = ":TSUpdate",
	opts = {
		highlight = { enable = true, disable = { "kotlin" } },
		ensure_installed = {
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
		},
	},
	config = function(_, opts)
		---@diagnostic disable-next-line: missing-fields
		require("nvim-treesitter.configs").setup(opts)
	end,
}
