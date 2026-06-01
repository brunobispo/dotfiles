return {
	"nvim-telescope/telescope.nvim",
	dependencies = {
		"nvim-lua/plenary.nvim",
		{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
	},
	keys = {
		{
			"<leader>p",
			function()
				local builtin = require("telescope.builtin")
				local ok = pcall(builtin.git_files, {})
				if not ok then
					builtin.find_files({})
				end
			end,
			desc = "Telescope project files",
		},
		{ "<leader>P", function() require("telescope.builtin").oldfiles() end, desc = "Telescope oldfiles" },
		{ "<leader>gs", function() require("telescope.builtin").git_status() end, desc = "Telescope git status" },
		{ "<leader>fg", function() require("telescope.builtin").live_grep() end, desc = "Telescope live grep" },
		{ "<leader>d", function() require("telescope.builtin").diagnostics() end, desc = "Telescope diagnostics" },
		{ "gr", function() require("telescope.builtin").lsp_references() end, desc = "Telescope LSP references" },
	},
	config = function()
		require("telescope").setup({
			defaults = {
				layout_strategy = "vertical",
				path_display = { "filename_first", reverse_directories = false },
				cache_picker = { num_pickers = 5 },
				vimgrep_arguments = {
					"rg",
					"--color=never",
					"--no-heading",
					"--with-filename",
					"--line-number",
					"--column",
					"--smart-case",
				},
			},
			pickers = {
				find_files = {
					previewer = false,
					find_command = {
						"fd",
						"--type",
						"f",
						"--hidden",
						"--strip-cwd-prefix",
						"-E",
						".git",
						"-E",
						"node_modules",
						"-E",
						".next",
						"-E",
						"vendor",
						"-E",
						"target",
						"-E",
						"dist",
						"-E",
						"build",
						"-E",
						".venv",
						"-E",
						"__pycache__",
					},
				},
				git_files = {
					previewer = false,
				},
			},
			extensions = {
				fzf = {
					fuzzy = true, -- false will only do exact matching
					override_generic_sorter = true, -- override the generic sorter
					override_file_sorter = true, -- override the file sorter
					case_mode = "smart_case", -- or "ignore_case" or "respect_case"
					-- the default case_mode is "smart_case"
				},
			},
		})

		require("telescope").load_extension("fzf")
	end,
}
