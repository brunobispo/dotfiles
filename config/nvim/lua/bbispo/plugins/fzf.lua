local function read_response(path)
	local file = io.open(path, "r")
	if not file then
		return
	end
	local contents = file:read("*a")
	file:close()
	local ok, response = pcall(vim.json.decode, contents)
	if ok and type(response) == "table" and type(response.references) == "table" then
		return response
	end
end

local function codex_project_root()
	local cwd = vim.fn.getcwd()
	local result = vim.fn.systemlist({ "git", "-C", cwd, "rev-parse", "--show-toplevel" })
	local root = vim.v.shell_error == 0 and result[1] or cwd
	return vim.uv.fs_realpath(root) or vim.fs.normalize(root)
end

local function codex_file_refs(scope, selected_session)
	scope = scope or "all"
	local project = codex_project_root()
	local cache_dir = vim.fn.expand("~/.cache/codex/file-refs")
	local paths = vim.fn.glob(cache_dir .. "/v2/*/*.json", false, true)
	-- Keep old caches usable until their project has produced new hook events.
	vim.list_extend(paths, vim.fn.glob(cache_dir .. "/*.json", false, true))
	table.sort(paths)
	local records = {}
	for _, path in ipairs(paths) do
		local response = read_response(path)
		local timestamp = response and tonumber(response.updated_at)
		if timestamp and timestamp > 0 and timestamp < 1e12 then
			table.insert(records, { response = response, timestamp = timestamp })
		end
	end
	table.sort(records, function(a, b) return a.timestamp > b.timestamp end)
	local references, seen = {}, {}
	local latest_session
	for _, record in ipairs(records) do
		local response = record.response
		local root = type(response.root) == "string" and (vim.uv.fs_realpath(response.root) or response.root) or nil
		local session = type(response.session_id) == "string" and response.session_id or "unknown"
		if (scope ~= "repo" or root == nil or root == project) and (scope ~= "session" or session == selected_session) then
			for _, reference in ipairs(response.references) do
				if type(reference) == "table" and type(reference.path) == "string" then
					local file = vim.uv.fs_realpath(reference.path)
					local stat = file and vim.uv.fs_stat(file)
						if stat and stat.type == "file" and (scope ~= "repo" or file:sub(1, #project + 1) == project .. "/") then
						local key = table.concat({ file, tostring(reference.line), tostring(reference.column) }, "\0")
						if not seen[key] then
							seen[key] = true
							latest_session = latest_session or session
							local match = vim.deepcopy(reference)
							match.path, match.root, match.session = file, root, session
							match.date = os.date("%Y-%m-%d %H:%M", math.floor(record.timestamp))
							table.insert(references, match)
						end
					end
				end
			end
		end
	end
	if #references == 0 then
		vim.notify("No existing Codex file references for " .. scope, vim.log.levels.INFO)
		return
	end

	local entries = {}
	for id, reference in ipairs(references) do
		local filename = vim.fn.fnamemodify(reference.path, ":t")
		local directory = vim.fn.fnamemodify(reference.path, ":h")
		if type(reference.line) == "number" then
			filename = filename .. ":" .. reference.line
			if type(reference.column) == "number" then
				filename = filename .. ":" .. reference.column
			end
		end
		local display = table.concat({ filename, directory, reference.root or "(legacy)", reference.date, reference.session:sub(1, 8) }, "\t")
		-- fzf returns the original row, including this hidden selection identity.
		table.insert(entries, id .. "\t" .. display:gsub("[\r\n]", " "))
	end

	require("fzf-lua").fzf_exec(entries, {
		prompt = "Codex files> ",
		previewer = false,
		winopts = { title = " Codex " .. scope .. " · ctrl-g all · ctrl-r repo · ctrl-s session " },
		fzf_opts = {
			["--tabstop"] = 1,
			["--delimiter"] = "\t",
			["--with-nth"] = "2..",
			["--nth"] = "..",
		},
		actions = {
			["ctrl-g"] = function() vim.schedule(function() codex_file_refs("all") end) end,
			["ctrl-r"] = function() vim.schedule(function() codex_file_refs("repo") end) end,
			["ctrl-s"] = function() vim.schedule(function() codex_file_refs("session", latest_session) end) end,
			["enter"] = function(selected)
				local id = selected[1] and tonumber(selected[1]:match("^(%d+)\t"))
				local reference = id and references[id]
				if not reference then
					return
				end
				vim.schedule(function()
					if vim.fn.filereadable(reference.path) ~= 1 then
						vim.notify("Codex file no longer exists: " .. reference.path, vim.log.levels.WARN)
						return
					end
					vim.cmd.drop(vim.fn.fnameescape(reference.path))
					if type(reference.line) == "number" then
						local line = math.max(1, math.min(math.floor(reference.line), vim.api.nvim_buf_line_count(0)))
						local text = vim.api.nvim_buf_get_lines(0, line - 1, line, false)[1]
						local column = type(reference.column) == "number" and math.floor(reference.column) or 1
						column = math.max(0, math.min(column - 1, math.max(#text - 1, 0)))
						vim.api.nvim_win_set_cursor(0, { line, column })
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
			function() codex_file_refs("all") end,
			desc = "Codex file references",
		},
	},
	opts = {
		"default",
		fzf_colors = { true, gutter = "-1" },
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
