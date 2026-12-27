local M = {}
local state = os.getenv("XDG_STATE_HOME")
if not state or state == "" then
  state = vim.fn.expand("~/.local/state")
end
local directory = state .. "/theme"

function M.mode()
  local file = io.open(directory .. "/mode", "r")
  if file then
    local mode = file:read("*l")
    file:close()
    if mode == "light" or mode == "dark" then
      return mode
    end
  end
  -- 远程环境和首次执行 theme apply 之前沿用终端的偏好。
  return os.getenv("TERTHEME") == "dark" and "dark" or "light"
end

local function apply(mode)
  vim.o.background = mode
  vim.cmd.colorscheme(mode == "dark" and "tokyonight-moon" or "vscode")
  vim.g.appearance_mode = mode
end

function M.setup()
  apply(M.mode())
  local function refresh()
    local mode = M.mode()
    if mode ~= vim.g.appearance_mode then
      apply(mode)
    end
  end

  local group = vim.api.nvim_create_augroup("DarklyTheme", { clear = true })
  vim.api.nvim_create_autocmd("FocusGained", { group = group, callback = refresh })
  -- 监视目录以兼容原子替换。没有本地主题目录时只在重新获得焦点时检查。
  if M.watcher or vim.fn.isdirectory(directory) == 0 then
    return
  end
  local watcher = vim.uv.new_fs_event()
  if watcher then
    local started = watcher:start(directory, {}, function(err, name)
      if not err and name == "mode" then
        vim.schedule(refresh)
      end
    end)
    if started then
      M.watcher = watcher
    else
      watcher:close()
    end
  end
end

return M
