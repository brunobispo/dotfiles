-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out, "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

local plugins = { { import = "bbispo.plugins" } }
local work_config = (vim.env.WORK_DOTFILES_DIR or vim.fn.expand("~/work-dotfiles")) .. "/config/nvim"
if vim.fn.isdirectory(work_config .. "/lua/work/plugins") == 1 then
	vim.opt.rtp:prepend(work_config)
	table.insert(plugins, { import = "work.plugins" })
end

require("lazy").setup({
	spec = plugins,
	checker = { enabled = false },
})
