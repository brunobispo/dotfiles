return {
	"stevearc/conform.nvim",
	dependencies = {
		{
			"williamboman/mason.nvim",
			opts = function(_, opts)
				opts.ensure_installed = opts.ensure_installed or {}
				table.insert(opts.ensure_installed, "js-debug-adapter")
			end,
		},
	},
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local conform = require("conform")

		-- prefer oxfmt > biome > prettier; first available one wins
		local js_formatters = { "oxfmt", "biome", "prettier", stop_after_first = true }

		local formatters_by_ft = {
			javascript = js_formatters,
			typescript = js_formatters,
			javascriptreact = js_formatters,
			typescriptreact = js_formatters,
			svg = { "prettier" },
			svelte = { "prettier" },
			css = { "prettier" },
			html = { "prettier" },
			json = { "oxfmt", "biome", "prettier", stop_after_first = true },
			yaml = { "prettier" },
			markdown = { "prettier" },
			lua = { "stylua" },
			python = { "isort", "black" },
		}

		conform.setup({
			formatters_by_ft = formatters_by_ft,
			formatters = {
				-- oxfmt is not built into conform; define it here.
				-- Resolves to a local node_modules/.bin/oxfmt when present.
				oxfmt = {
					command = require("conform.util").find_executable({
						"node_modules/.bin/oxfmt",
					}, "oxfmt"),
					stdin = true,
					args = { "--stdin-filepath", "$FILENAME" },
				},
			},
			format_on_save = {
				lsp_fallback = true,
				async = false,
				timeout_ms = 500,
			},
		})

		vim.keymap.set({ "n", "v" }, "<leader>ff", function()
			conform.format({
				lsp_fallback = true,
				async = false,
				timeout_ms = 500,
			})
		end, { desc = "Format file or range (in visual mode)" })
	end,
}
