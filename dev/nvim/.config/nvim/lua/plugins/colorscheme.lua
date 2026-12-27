return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        require("config.appearance").setup()
      end,
    },
  },
  { "folke/tokyonight.nvim", lazy = true, opts = { style = "moon" } },
  {
    "Mofiqul/vscode.nvim",
    lazy = true,
    opts = {
      style = "light",
      transparent = true,
      italic_comments = true,
      underline_links = true,
      disable_nvimtree_bg = true,
      terminal_colors = true,
      color_overrides = { vscLineNumber = "#000000" },
      group_overrides = {
        Cursor = { fg = "#000080", bg = "#b5cea8", bold = true },
      },
    },
  },
}
