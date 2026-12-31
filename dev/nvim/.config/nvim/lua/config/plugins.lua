local function gh(repo)
  return "https://github.com/" .. repo
end

vim.pack.add({
  gh("AkiraLyu/nvim-plugins"),
  { src = gh("saghen/blink.cmp"), version = vim.version.range("1") },
  gh("folke/snacks.nvim"),
  gh("folke/flash.nvim"),
  gh("folke/which-key.nvim"),
  gh("nvim-mini/mini.pairs"),
  gh("folke/ts-comments.nvim"),
  gh("folke/todo-comments.nvim"),
  gh("folke/tokyonight.nvim"),
  gh("Mofiqul/vscode.nvim"),
  gh("nvim-lualine/lualine.nvim"),
  gh("nvim-mini/mini.icons"),
  gh("MunifTanjim/nui.nvim"), -- Noice 的界面依赖
  gh("folke/noice.nvim"),
})

-- 这两个子目录各有 plugin/ 入口，启动时由 Neovim 自动调用 setup。
local personal = vim.pack.get({ "nvim-plugins" }, { info = false })[1]
for _, dir in ipairs({ "fcitx-switch", "nvimtex" }) do
  vim.opt.runtimepath:append(vim.fs.joinpath(personal.path, dir))
end

require("config.appearance")
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()
require("config.snacks")
require("mini.pairs").setup({ modes = { insert = true, command = true } })
require("ts-comments").setup()
require("flash").setup()
require("todo-comments").setup()
require("config.completion")

require("which-key").setup({ preset = "helix" })
require("which-key").add({
  { "<leader>b", group = "缓冲区" },
  { "<leader>c", group = "代码" },
  { "<leader>f", group = "文件" },
  { "<leader>g", group = "Git" },
  { "<leader>s", group = "搜索" },
  { "<leader>u", group = "显示" },
  { "<leader>w", group = "窗口" },
})
vim.o.showmode = false
require("lualine").setup({
  options = { globalstatus = true, disabled_filetypes = { statusline = { "snacks_dashboard" } } },
  sections = {
    lualine_b = { "branch", "diff", "diagnostics" },
    lualine_c = { { "filename", path = 1 } },
  },
})
require("noice").setup({
  -- 函数签名由 Blink 显示，通知由 Snacks 接管。
  lsp = { signature = { enabled = false } },
  notify = { enabled = false },
  presets = { command_palette = true, long_message_to_split = true },
})
