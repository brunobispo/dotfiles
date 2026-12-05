return {
	"CopilotC-Nvim/CopilotChat.nvim",
	dependencies = {
		{ "github/copilot.vim" },
		{ "nvim-lua/plenary.nvim", branch = "master" }, -- for curl, log and async functions
	},
	build = "make tiktoken",
	opts = {
		mappings = {
			submit_prompt = {
				normal = "<Leader>s",
				insert = "<C-s>",
			},
			show_diff = {
				full_diff = true,
			},
		},
	},
}
