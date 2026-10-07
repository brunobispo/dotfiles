local function project_root()
	local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
	return vim.uv.fs_realpath(root) or vim.fs.normalize(root)
end

local function codex_file_refs()
	local root = project_root()
	local cache_file = vim.fn.expand("~/.cache/codex/file-refs/") .. vim.fn.sha256(root) .. ".json"
	local file = io.open(cache_file, "r")
	if not file then
		vim.notify("No cached Codex file references for this project", vim.log.levels.WARN)
		return
	end

	local contents = file:read("*a")
	file:close()
	local ok, cache = pcall(vim.json.decode, contents)
	if not ok or type(cache.references) ~= "table" or #cache.references == 0 then
		vim.notify("The latest Codex response did not mention any local files", vim.log.levels.INFO)
		return
	end

	local entries = {}
	local references = {}
	for _, reference in ipairs(cache.references) do
		table.insert(entries, reference.display)
		references[reference.display] = reference
	end

	require("fzf-lua").fzf_exec(entries, {
		prompt = "Codex files> ",
		previewer = false,
		actions = {
			["enter"] = function(selected)
				local reference = references[selected[1]]
				if not reference then
					return
				end
				vim.schedule(function()
					vim.cmd.drop(vim.fn.fnameescape(reference.path))
					if reference.line then
						vim.api.nvim_win_set_cursor(0, {
							reference.line,
							math.max((reference.column or 1) - 1, 0),
						})
						vim.cmd.normal({ "zz", bang = true })
					end
				end)
			end,
		},
	})
end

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
				require("fzf-lua").files()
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
		{
			"<leader>co",
			codex_file_refs,
			desc = "Codex file references",
		},
	},
	opts = {
		"default",
		defaults = {
			formatter = { "path.filename_first", 2 },
		},
		files = {
			follow = true,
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
