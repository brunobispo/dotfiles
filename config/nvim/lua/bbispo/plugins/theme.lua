return {
  "rose-pine/neovim",
  name = "rose-pine",
  lazy = false,    -- make sure we load this during startup if it is your main colorscheme
  priority = 1000, -- make sure to load this before all the other start plugins
  config = function()
    require("rose-pine").setup({
      variant = "dawn",
      -- Transparent background: nvim inherits the tmux pane's tint (dim when unfocused)
      styles = { italic = false, transparency = true },
      highlight_groups = {
        NeoTreeStatusLine = { fg = "subtle", bg = "NONE" },
        NeoTreeStatusLineNC = { fg = "muted", bg = "NONE" },
        WinSeparator = { fg = "highlight_high" },
        StatusLine = { bg = "overlay" },
        StatusLineNC = { bg = "overlay" },
        CursorLine = { bg = "highlight_low" },
        FzfLuaNormal = { fg = "text" },
        FzfLuaCursorLine = { bg = "highlight_med" },
        -- Diff (fugitive, diffview, :diffthis): green = added, red = removed
        DiffAdd = { bg = "#d3e8d0" },
        DiffDelete = { bg = "#f3d2d8" },
        DiffChange = { bg = "#ece4f0" },
        DiffText = { bg = "#d9c9e6", bold = true },
        diffAdded = { fg = "#2f7d4f", bg = "#d3e8d0" },
        diffRemoved = { fg = "#b4637a", bg = "#f3d2d8" },
        diffLine = { fg = "pine", bold = true },
        diffSubname = { fg = "iris" },
        GitSignsAdd = { fg = "#2f7d4f" },
        GitSignsDelete = { fg = "#b4637a" },
        GitSignsChange = { fg = "gold" },
        TelescopeBorder = { fg = "highlight_high", bg = "overlay" },
        TelescopeNormal = { bg = "overlay" },
        TelescopePromptNormal = { bg = "highlight_med" },
        TelescopePromptBorder = { fg = "highlight_med", bg = "highlight_med" },
        TelescopeResultsNormal = { bg = "overlay" },
        TelescopePreviewNormal = { bg = "surface" },
      },
    })
    vim.cmd.colorscheme "rose-pine"
  end,
}
