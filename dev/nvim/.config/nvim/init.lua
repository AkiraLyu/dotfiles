vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("config.options")
require("config.lsp")

local ok, err = pcall(require, "config.plugins")
if not ok then
  vim.notify("插件初始化失败，原生 LSP 仍可使用\n" .. err, vim.log.levels.ERROR)
end
require("config.keymaps")
