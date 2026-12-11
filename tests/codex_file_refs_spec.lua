local base = vim.uv.fs_realpath(vim.env.CODEX_TEST_DIR)
local project = base .. "/project"
local nested = project .. "/nested"
local sibling = base .. "/project-other"
local cache = base .. "/.cache/codex/file-refs"
vim.fn.mkdir(nested, "p")
vim.fn.mkdir(sibling, "p")
vim.fn.mkdir(cache .. "/v2/project", "p")
vim.fn.writefile({ "first", "last" }, nested .. "/file.lua")
vim.fn.writefile({ "other" }, sibling .. "/file.lua")
vim.fn.writefile({ "outside" }, project .. "/outside.lua")
assert(vim.uv.fs_symlink(project, base .. "/alias"))

local function record(name, time, refs, session, root)
	vim.fn.writefile({ vim.json.encode({ updated_at = time, references = refs, session_id = session, root = root or project }) }, cache .. "/" .. name)
end

local function ref(path, line, column)
	return { path = path, display = "duplicate", line = line, column = column }
end

record("legacy.json", 10, { ref(nested .. "/file.lua", 1) }, "legacy")
record("v2/project/useful.json", 20.5, {
	ref(nested .. "/file.lua", 1),
	ref(nested .. "/file.lua", 99, 99),
	ref(sibling .. "/file.lua", 1),
	ref(project .. "/outside.lua", 1),
	ref(nested .. "/deleted.lua", 1),
	{},
}, "session-new")
record("v2/project/empty.json", 30, {}, "empty")
record("v2/project/other.json", 40, { ref(sibling .. "/file.lua", 1) }, "other", sibling)
vim.fn.writefile({ "bad json" }, cache .. "/v2/project/broken.json")
vim.fn.writefile({ "null" }, cache .. "/v2/project/null.json")
record("v2/project/invalid-time.json", 1e100, { ref(nested .. "/file.lua", 1) }, "invalid")

local captured, notice
package.loaded["fzf-lua"] = {
	fzf_exec = function(entries, options)
		captured = { entries = entries, options = options }
	end,
}
vim.notify = function(message)
	notice = message
end
local spec = dofile(vim.env.DOTFILES_TEST_ROOT .. "/config/nvim/lua/bbispo/plugins/fzf.lua")
local picker
for _, mapping in ipairs(spec.keys) do
	if mapping[1] == "<leader>co" then
		picker = mapping[2]
	end
end
assert(picker)
local function check(count, scope)
	captured = nil
	picker()
	assert(captured, notice)
	assert(#captured.entries == count, vim.inspect(captured.entries))
	assert(captured.options.winopts.title:find(scope, 1, true))
	return captured
end

-- Global history spans projects and responses, with newest references first.
vim.cmd.cd(nested)
vim.cmd.edit(sibling .. "/file.lua")
local result = check(4, "all")
assert(result.entries[1]:find(sibling, 1, true))
assert(result.entries[2]:find("file.lua:1", 1, true))
assert(result.entries[3]:find("file.lua:99:99", 1, true))
assert(result.entries[4]:find("outside.lua", 1, true))
result.options.actions.enter({ result.entries[3] })
assert(vim.wait(1000, function()
	return vim.api.nvim_buf_get_name(0) == nested .. "/file.lua"
end))
assert(vim.deep_equal(vim.api.nvim_win_get_cursor(0), { 2, 3 }))

-- Vanished files disappear, while older references remain.
vim.fn.writefile({ "temporary" }, nested .. "/new.lua")
record("v2/project/new.json", 45, { ref(nested .. "/new.lua", 1) }, "new")
check(5, "all")
vim.fn.delete(nested .. "/new.lua")
check(4, "all")

vim.cmd.cd(project)
result = check(4, "all")
captured = nil
result.options.actions["ctrl-r"]()
assert(vim.wait(1000, function() return captured ~= nil end))
assert(#captured.entries == 3, vim.inspect(captured.entries))
result = captured
captured = nil
result.options.actions["ctrl-s"]()
assert(vim.wait(1000, function() return captured ~= nil end))
assert(#captured.entries == 4, vim.inspect(captured.entries))

-- Repeated references collapse to the newest occurrence.
record("v2/project/duplicates.json", 50, {
	ref(nested .. "/file.lua", 1), ref(nested .. "/file.lua", 1),
}, "duplicates")
result = check(4, "all")
assert(result.entries[1]:find("file.lua:1", 1, true))

-- Legacy-only history still works, and vanished matches fall back to it.
vim.fn.delete(cache .. "/v2", "rf")
check(1, "all")
vim.fn.delete(nested .. "/file.lua")
captured = nil
picker()
assert(not captured)
assert(notice:find("No existing Codex file references for", 1, true))
print("Codex picker checks passed")
