local function map(key, action, desc, mode)
  vim.keymap.set(mode or "n", key, action, { desc = desc, silent = true })
end

map("gl", vim.diagnostic.open_float, "查看诊断")
map("<leader>cd", vim.diagnostic.open_float, "查看诊断")
map("gcA", function()
  local prefix, suffix = vim.bo.commentstring:match("^(.-)%%s(.*)$")
  local line = vim.api.nvim_get_current_line() .. " " .. (prefix or "// ")
  vim.api.nvim_set_current_line(line .. (suffix or ""))
  if suffix and suffix ~= "" then
    vim.api.nvim_win_set_cursor(0, { vim.fn.line("."), #line })
    vim.cmd.startinsert()
  else
    vim.cmd.startinsert({ bang = true })
  end
end, "行尾注释")
map("<C-s>", "<cmd>write<cr><esc>", "保存", { "n", "i", "x", "s" })
map("<Esc>", "<cmd>nohlsearch<cr><Esc>", "清除搜索高亮")
for _, k in ipairs({ "j", "k" }) do
  vim.keymap.set({ "n", "x" }, k, "v:count == 0 ? 'g" .. k .. "' : '" .. k .. "'", { expr = true, silent = true })
end
for _, k in ipairs({ "h", "j", "k", "l" }) do
  map("<C-" .. k .. ">", "<C-w>" .. k, "切换窗口")
end
map("<leader>-", "<C-w>s", "上下分屏")
map("<leader>|", "<C-w>v", "左右分屏")
map("<leader>wd", "<C-w>c", "关闭窗口")
map("H", "<cmd>bprevious<cr>", "上一个缓冲区")
map("L", "<cmd>bnext<cr>", "下一个缓冲区")
map("<", "<gv", "减少缩进", "x")
map(">", ">gv", "增加缩进", "x")
map("<A-j>", "<cmd>move .+1<cr>==", "下移一行")
map("<A-k>", "<cmd>move .-2<cr>==", "上移一行")
map("<leader>qq", "<cmd>qa<cr>", "退出")

if not _G.Snacks then
  return
end

-- 默认跟随当前文件的工作区，大写快捷键使用 :pwd。
local function root()
  local client = vim.lsp.get_clients({ bufnr = 0 })[1]
  return (client and client.root_dir) or vim.fs.root(0, { ".git", "lua" }) or vim.fn.getcwd()
end
local function picker(source)
  return function()
    Snacks.picker[source]()
  end
end
local function project(source)
  return function()
    Snacks.picker[source]({ cwd = root() })
  end
end
local function terminal()
  Snacks.terminal.focus(nil, { cwd = root() })
end

map("<leader><space>", project("files"), "查找文件")
map("<leader>ff", project("files"), "查找文件")
map("<leader>fF", picker("files"), "当前目录文件")
map("<leader>fc", function()
  Snacks.picker.files({ cwd = vim.fn.stdpath("config"), follow = true })
end, "Neovim 配置")
map("<leader>fr", picker("recent"), "最近文件")
map("<leader>fp", picker("projects"), "项目")
map("<leader>e", function()
  Snacks.explorer({ cwd = root() })
end, "项目文件树")
map("<leader>E", function()
  Snacks.explorer()
end, "当前目录文件树")
map("<leader>,", picker("buffers"), "缓冲区")
map("<leader>bd", function()
  Snacks.bufdelete()
end, "关闭缓冲区")
map("<leader>/", project("grep"), "搜索项目")
map("<leader>sg", project("grep"), "搜索项目")
map("<leader>sG", picker("grep"), "搜索当前目录")
map("<leader>sw", project("grep_word"), "搜索当前词或选区", { "n", "x" })
map("<leader>sb", picker("lines"), "当前文件行")
map("<leader>sk", picker("keymaps"), "快捷键")
map("<leader>sh", picker("help"), "帮助")
map("<leader>sd", picker("diagnostics"), "诊断")
map("<leader>st", project("todo_comments"), "搜索 TODO")
map("<leader>gs", project("git_status"), "Git 状态")
map("<leader>gd", project("git_diff"), "Git 差异")
map("<leader>gl", project("git_log"), "Git 日志")
map("<leader>n", picker("notifications"), "通知历史")
map("<leader>ft", terminal, "项目终端")
map("<leader>fT", function()
  Snacks.terminal()
end, "当前目录终端")
map("<C-/>", terminal, "项目终端")
map("<C-_>", terminal, "项目终端")
map("]t", function()
  require("todo-comments").jump_next()
end, "下一条 TODO")
map("[t", function()
  require("todo-comments").jump_prev()
end, "上一条 TODO")
map("s", function()
  require("flash").jump()
end, "Flash 跳转", { "n", "x", "o" })
map("S", function()
  require("flash").treesitter()
end, "语法树选择", { "n", "x", "o" })
map("<C-Space>", function()
  require("flash").treesitter({ actions = { ["<C-Space>"] = "next", ["<BS>"] = "prev" } })
end, "语法树扩选", { "n", "x", "o" })
Snacks.toggle.zoom():map("<leader>wm")
Snacks.toggle.option("spell", { name = "拼写检查" }):map("<leader>us")
Snacks.toggle.option("wrap", { name = "换行" }):map("<leader>uw")
Snacks.toggle.option("conceallevel", { name = "隐藏标记", off = 0, on = 3 }):map("<leader>uc")
Snacks.toggle.inlay_hints():map("<leader>uh")
Snacks.toggle.diagnostics():map("<leader>ud")
