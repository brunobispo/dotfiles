-- Kotlin + Bazel LSP via brexhq/kotlin-language-server-bazel-support.
-- On first .kt open, downloads the server and aspect into INSTALL_DIR.

vim.filetype.add({
	extension = {
		kt = "kotlin",
		kts = "kotlin",
		bzl = "starlark",
		bazel = "starlark",
	},
	filename = {
		BUILD = "starlark",
		["BUILD.bazel"] = "starlark",
		WORKSPACE = "starlark",
		["WORKSPACE.bazel"] = "starlark",
		["MODULE.bazel"] = "starlark",
	},
	pattern = {
		[".*%.bazelproject"] = "yaml",
	},
})

local SERVER_VERSION = "v1.6.5-bazel"
local ASPECT_VERSION = "v0.6.0"
local INSTALL_DIR = vim.fn.expand("~/.local/share/kotlin-bazel-lsp")
local SERVER_BIN = INSTALL_DIR .. "/server/bin/kotlin-language-server"
local ASPECT_DIR = INSTALL_DIR .. "/aspectSources"
local VERSION_FILE = INSTALL_DIR .. "/version"

local SERVER_URL = "https://github.com/brexhq/kotlin-language-server-bazel-support/releases/download/"
	.. SERVER_VERSION
	.. "/kotlin-language-server.zip"
local ASPECT_URL = "https://github.com/brexhq/bazel-kotlin-vscode-extension/releases/download/"
	.. ASPECT_VERSION
	.. "/kls-aspect-bazel"

local INSTALLED_TAG = SERVER_VERSION .. "+" .. ASPECT_VERSION

-- The aspect's stdlib.bzl only recognizes the kotlin stdlib when its jar path
-- ends in "-stdlib.jar". The brex rules_kotlin toolchain instead sources the
-- stdlib from Maven via rules_jvm_external, whose jars are both version-stamped
-- and "processed_"-prefixed (e.g. processed_kotlin-stdlib-1.9.23.jar), so the
-- match never fires, the stdlib provider is nil, and the aspect crashes with
-- "'NoneType' value has no field or method 'path'" on every kt_jvm_library.
-- Match the base stdlib jar by substring while excluding the
-- jdk7/jdk8/js/common/sources siblings. Idempotent: a no-op once upstream
-- changes the matcher.
local STDLIB_PATCH = [[s/\Qclass_jar.path.endswith("-stdlib.jar")\E/("kotlin-stdlib" in class_jar.basename and "-jdk" not in class_jar.basename and "-js" not in class_jar.basename and "-common" not in class_jar.basename and "-sources" not in class_jar.basename)/g]]

local function is_installed()
	if vim.fn.executable(SERVER_BIN) ~= 1 then
		return false
	end
	if vim.fn.filereadable(INSTALL_DIR .. "/server/lib/kotlin-stdlib-2.1.0.jar") ~= 1 then
		return false
	end
	if vim.fn.filereadable(ASPECT_DIR .. "/7/bazel/aspect/MODULE.bazel") ~= 1 then
		return false
	end
	if vim.fn.filereadable(ASPECT_DIR .. "/8/bazel/aspect/MODULE.bazel") ~= 1 then
		return false
	end
	local version = vim.trim(vim.fn.system("cat " .. vim.fn.shellescape(VERSION_FILE) .. " 2>/dev/null") or "")
	return version == INSTALLED_TAG
end

-- Run a shell command in a bottom terminal split, leaving focus in `orig_win`.
-- Calls `on_done(exit_code)` on the main loop after the process exits.
local function run_in_split(cmd, cwd, on_done)
	local orig_win = vim.api.nvim_get_current_win()
	vim.cmd("botright 15new")
	local term_buf = vim.api.nvim_get_current_buf()
	vim.fn.termopen(cmd .. " ; echo '[kotlin] exit '\"$?\"", {
		cwd = cwd,
		on_exit = function(_, exit_code, _)
			vim.schedule(function()
				if on_done then
					on_done(exit_code)
				end
			end)
		end,
	})
	vim.cmd("normal! G")
	vim.api.nvim_set_current_win(orig_win)
	vim.keymap.set("n", "q", "<cmd>bdelete! " .. term_buf .. "<cr>", { buffer = term_buf, silent = true })
end

local function install(on_done)
	vim.fn.mkdir(INSTALL_DIR, "p")
	local tmp = vim.fn.tempname() .. "-kls"
	local cmd = table.concat({
		"set -e",
		"mkdir -p " .. vim.fn.shellescape(tmp),
		"cd " .. vim.fn.shellescape(tmp),
		"echo '[kotlin] downloading server " .. SERVER_VERSION .. "...'",
		"curl -fL --progress-bar -o kls.zip " .. vim.fn.shellescape(SERVER_URL),
		"echo '[kotlin] downloading aspect " .. ASPECT_VERSION .. " (bazel 7 + 8)...'",
		"curl -fL --progress-bar -o asp7.zip " .. vim.fn.shellescape(ASPECT_URL .. "7.zip"),
		"curl -fL --progress-bar -o asp8.zip " .. vim.fn.shellescape(ASPECT_URL .. "8.zip"),
		"echo '[kotlin] extracting...'",
		"rm -rf " .. vim.fn.shellescape(INSTALL_DIR .. "/server"),
		"rm -rf " .. vim.fn.shellescape(ASPECT_DIR),
		"mkdir -p " .. vim.fn.shellescape(ASPECT_DIR .. "/7") .. " " .. vim.fn.shellescape(ASPECT_DIR .. "/8"),
		"unzip -q kls.zip -d " .. vim.fn.shellescape(INSTALL_DIR),
		"unzip -q asp7.zip -d " .. vim.fn.shellescape(ASPECT_DIR .. "/7"),
		"unzip -q asp8.zip -d " .. vim.fn.shellescape(ASPECT_DIR .. "/8"),
		-- Patch both aspect copies (bazel 7 + 8) so the stdlib matcher accepts
		-- the brex toolchain's versioned Maven stdlib jar. perl -i for mac/linux.
		"echo '[kotlin] patching aspect stdlib matcher...'",
		"for v in 7 8; do perl -i -pe "
			.. vim.fn.shellescape(STDLIB_PATCH)
			.. " "
			.. vim.fn.shellescape(ASPECT_DIR)
			.. "/$v/bazel/aspect/stdlib.bzl; done",
		"chmod +x " .. vim.fn.shellescape(SERVER_BIN),
		"echo " .. vim.fn.shellescape(INSTALLED_TAG) .. " > " .. vim.fn.shellescape(VERSION_FILE),
		"rm -rf " .. vim.fn.shellescape(tmp),
		"echo '[kotlin] installed to " .. INSTALL_DIR .. "'",
	}, " && ")

	run_in_split("bash -c " .. vim.fn.shellescape(cmd), vim.fn.getcwd(), function(exit_code)
		if exit_code == 0 then
			vim.notify("[kotlin] install complete", vim.log.levels.INFO)
			if on_done then
				on_done()
			end
		else
			vim.notify("[kotlin] install failed (exit " .. exit_code .. "); see terminal split", vim.log.levels.ERROR)
		end
	end)
end

local function workspace_root()
	local found = vim.fs.find(
		{ "MODULE.bazel", "WORKSPACE", "WORKSPACE.bazel" },
		{ upward = true, path = vim.fn.expand("%:p:h") }
	)
	if found and found[1] then
		return vim.fs.dirname(found[1])
	end
	return vim.fn.getcwd()
end

local function bazel_package(filepath, root)
	local dir = vim.fs.dirname(filepath)
	local found = vim.fs.find({ "BUILD", "BUILD.bazel" }, { upward = true, path = dir, type = "file" })
	if not found or not found[1] then
		return nil
	end
	local pkg_dir = vim.fs.dirname(found[1])
	if pkg_dir == root then
		return "//:all"
	end
	if vim.startswith(pkg_dir, root .. "/") then
		return "//" .. pkg_dir:sub(#root + 2) .. ":all"
	end
	return nil
end

local function refresh_classpath(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf, name = "kotlin_language_server" })) do
		client:exec_cmd({ command = "kotlinRefreshBazelClassPath", arguments = {} })
		local uri = vim.uri_from_bufnr(buf)
		local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
		local text = table.concat(lines, "\n")
		client.notify("textDocument/didClose", { textDocument = { uri = uri } })
		client.notify("textDocument/didOpen", {
			textDocument = { uri = uri, languageId = "kotlin", version = 1, text = text },
		})
	end
end

local function bazel_build(targets, root)
	if not targets or targets == "" then
		vim.notify("[kotlin] no Bazel package found for current file", vim.log.levels.WARN)
		return
	end
	if not is_installed() then
		vim.notify("[kotlin] not installed yet; run :KotlinInstall first", vim.log.levels.ERROR)
		return
	end

	local bazel_version = vim.trim(vim.fn.system("cat " .. root .. "/.bazelversion 2>/dev/null") or "")
	local major = tonumber(bazel_version:match("^(%d+)") or "") or 7
	local aspect_path = ASPECT_DIR .. "/" .. major .. "/bazel/aspect"
	local repo_flag = major >= 8 and ("--inject_repository=bazel_kotlin_lsp=" .. aspect_path)
		or ("--override_repository=bazel_kotlin_lsp=" .. aspect_path)
	local aspects_flag = major >= 8 and "--aspects=@bazel_kotlin_lsp//:kotlin_lsp_info.bzl%kotlin_lsp_aspect"
		or "--aspects=@@bazel_kotlin_lsp//:kotlin_lsp_info.bzl%kotlin_lsp_aspect"

	local cmd = table.concat({
		"bazel",
		"build",
		vim.fn.shellescape(repo_flag),
		vim.fn.shellescape(aspects_flag),
		"--output_groups=+lsp_infos",
		"--tool_tag=bazelkls:neovim",
		vim.fn.shellescape(targets),
	}, " ")

	local buf = vim.api.nvim_get_current_buf()
	run_in_split(cmd, root, function(exit_code)
		if exit_code == 0 then
			vim.notify("[kotlin] build succeeded, refreshing classpath...", vim.log.levels.INFO)
			refresh_classpath(buf)
		end
	end)
end

local function configure_lsp()
	local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
	local capabilities = ok_cmp and cmp_lsp.default_capabilities() or vim.lsp.protocol.make_client_capabilities()
	capabilities.textDocument.foldingRange = { dynamicRegistration = false, lineFoldingOnly = true }

	vim.lsp.config("kotlin_language_server", {
		cmd = { SERVER_BIN },
		capabilities = capabilities,
		filetypes = { "kotlin" },
		root_markers = {
			"MODULE.bazel",
			"WORKSPACE",
			"WORKSPACE.bazel",
			"settings.gradle",
			"settings.gradle.kts",
			"build.gradle",
			"build.gradle.kts",
			"pom.xml",
			".git",
		},
		init_options = {
			storagePath = vim.fn.stdpath("data") .. "/kotlin-ls",
			lazyCompilation = true,
			formattingConfiguration = {
				formatter = "ktlint",
				ktlint = {
					ktlintPath = "ktlint",
					editorConfigPath = ".editorconfig",
				},
			},
		},
	})
	vim.lsp.enable("kotlin_language_server")
end

vim.api.nvim_create_user_command("KotlinBazelBuild", function()
	local root = workspace_root()
	local pkg = bazel_package(vim.api.nvim_buf_get_name(0), root)
	bazel_build(pkg, root)
end, { desc = "Build current buffer's Bazel package with the LSP aspect" })

vim.api.nvim_create_user_command("KotlinRefreshClasspath", function()
	refresh_classpath()
	vim.notify("[kotlin] sent kotlinRefreshBazelClassPath", vim.log.levels.INFO)
end, { desc = "Tell kotlin-language-server to re-read bazel-out/ classpath files" })

vim.api.nvim_create_user_command("KotlinInstall", function()
	install(configure_lsp)
end, { desc = "(Re)install kotlin-language-server and Bazel aspect" })

if is_installed() then
	configure_lsp()
else
	local function trigger_install()
		vim.notify("[kotlin] first-time setup: downloading server + aspect...", vim.log.levels.INFO)
		install(configure_lsp)
	end
	-- Catch any kotlin buffer already loaded (e.g. when this plugin loads after
	-- the file was opened) plus any future ones.
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.bo[buf].filetype == "kotlin" then
			vim.schedule(trigger_install)
			return {}
		end
	end
	vim.api.nvim_create_autocmd("FileType", {
		pattern = "kotlin",
		once = true,
		callback = trigger_install,
	})
end

return {}
