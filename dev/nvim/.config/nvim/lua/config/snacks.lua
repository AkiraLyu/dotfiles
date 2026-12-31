require("snacks").setup({
  bigfile = { enabled = true },
  -- 目录参数交给 Neovim 0.13 的 nvim.dir，空格 e 打开 Snacks 文件树。
  explorer = { enabled = true, replace_netrw = false },
  picker = { enabled = true },
  quickfile = { enabled = true },
  indent = { enabled = true },
  input = { enabled = true },
  notifier = { enabled = true },
  scope = { enabled = true },
  scroll = { enabled = true },
  statuscolumn = { enabled = true },
  words = { enabled = true },
  terminal = {
    win = {
      keys = {
        hide_slash = { "<C-/>", "hide", mode = "t" },
        hide_underscore = { "<C-_>", "hide", mode = "t" },
      },
    },
  },
  dashboard = {
    sections = { { section = "header" }, { section = "keys", gap = 1, padding = 1 } },
    preset = {
      header = [[
 █████╗ ██╗  ██╗██╗██████╗  █████╗
 ██╔══██╗██║ ██╔╝██║██╔══██╗██╔══██╗
 ███████║█████╔╝ ██║██████╔╝███████║
 ██╔══██║██╔═██╗ ██║██╔══██╗██╔══██║
 ██║  ██║██║  ██╗██║██║  ██║██║  ██║
 ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝╚═╝  ╚═╝╚═╝  ╚═╝
]],
      -- stylua: ignore
      keys = {
        { icon = " ", key = "f", desc = "Find File", action = function() Snacks.picker.files() end },
        { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
        { icon = " ", key = "g", desc = "Find Text", action = function() Snacks.picker.grep() end },
        { icon = " ", key = "r", desc = "Recent Files", action = function() Snacks.picker.recent() end },
        { icon = " ", key = "c", desc = "Config", action = function() Snacks.picker.files({ cwd = vim.fn.stdpath("config"), follow = true }) end },
        { icon = " ", key = "q", desc = "Quit", action = ":qa" },
      },
    },
  },
})
