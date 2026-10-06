return {
	"ibhagwan/fzf-lua",
	dependencies = {
		"nvim-tree/nvim-web-devicons",
		{ "junegunn/fzf", build = "./install --bin" },
	},
	keys = {
		{
			"<leader>p",
			function()
				require("fzf-lua").git_files()
			end,
			desc = "Project files",
		},
		{
			"<leader>P",
			function()
				require("fzf-lua").oldfiles()
			end,
			desc = "Old files",
		},
		{
			"<leader>gs",
			function()
				require("fzf-lua").git_status()
			end,
			desc = "Git status",
		},
		{
			"<leader>fg",
			function()
				require("fzf-lua").live_grep_native()
			end,
			desc = "Live grep",
		},
		{
			"<leader>d",
			function()
				require("fzf-lua").diagnostics_workspace()
			end,
			desc = "Diagnostics",
		},
		{
			"gr",
			function()
				require("fzf-lua").lsp_references()
			end,
			desc = "LSP references",
		},
	},
	opts = {
		"default",
		defaults = {
			formatter = { "path.filename_first", 2 },
		},
		files = {
			previewer = false,
		},
		git = {
			files = {
				cmd = "git ls-files --cached --others",
				previewer = false,
			},
		},
	},
}
