require("tokyonight").setup({ style = "moon" })
require("vscode").setup({
  style = "light",
  transparent = true,
  italic_comments = true,
  underline_links = true,
  terminal_colors = true,
  color_overrides = { vscLineNumber = "#000000" },
  group_overrides = { Cursor = { fg = "#000080", bg = "#b5cea8", bold = true } },
})

local dir = vim.fs.joinpath(vim.fs.dirname(vim.fn.stdpath("state")), "theme")
local function refresh()
  local path = dir .. "/mode"
  local mode = vim.fn.filereadable(path) == 1 and vim.fn.readfile(path, "", 1)[1] or nil
  if mode ~= "light" and mode ~= "dark" then
    mode = vim.env.TERTHEME == "dark" and "dark" or "light"
  end
  if mode == vim.g.appearance_mode then
    return
  end
  vim.o.background = mode
  vim.cmd.colorscheme(mode == "dark" and "tokyonight-moon" or "vscode")
  vim.g.appearance_mode = mode
end

refresh()
local group = vim.api.nvim_create_augroup("DarklyTheme", { clear = true })
vim.api.nvim_create_autocmd("FocusGained", { group = group, callback = refresh })
-- 监视目录，兼容主题脚本原子替换 mode 文件。
if vim.fn.isdirectory(dir) == 1 then
  local watcher = vim.uv.new_fs_event()
  if watcher then
    watcher:start(dir, {}, function(err, name)
      if not err and name == "mode" then
        vim.schedule(refresh)
      end
    end)
    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = group,
      callback = function()
        watcher:close()
      end,
    })
  end
end
