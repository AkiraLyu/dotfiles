local opt = vim.opt
opt.number = true
opt.cursorline = true
opt.signcolumn = "yes"
opt.laststatus = 3
opt.wrap = true
opt.linebreak = true
opt.smoothscroll = true
opt.scrolloff = 4
opt.sidescrolloff = 8
opt.conceallevel = 3
opt.list = true
opt.termguicolors = true
opt.expandtab = true
opt.tabstop = 4
opt.softtabstop = 4
opt.shiftwidth = 4
opt.shiftround = true
opt.smartindent = true
opt.splitright = true
opt.splitbelow = true
opt.splitkeep = "screen"
opt.ignorecase = true
opt.smartcase = true
opt.grepprg = "rg --vimgrep"
opt.grepformat = "%f:%l:%c:%m"
opt.clipboard = "unnamedplus"
opt.confirm = true
opt.autowrite = true
opt.undofile = true
opt.undolevels = 10000
opt.updatetime = 200
opt.timeoutlen = 300
opt.virtualedit = "block"
opt.foldlevel = 99
vim.g.markdown_recommended_style = 0
-- 以 LaTeX 处理不含导言区的章节，匹配个人 tex 片段。
vim.g.tex_flavor = "latex"

local group = vim.api.nvim_create_augroup("Editor", { clear = true })
local function on(event, callback, pattern)
  vim.api.nvim_create_autocmd(event, { group = group, pattern = pattern, callback = callback })
end

on("FileType", function()
  vim.opt_local.conceallevel = 0
end, { "tex", "plaintex", "json", "jsonc", "json5" })

on("FileType", function()
  vim.opt_local.spell = true
end, { "text", "markdown", "gitcommit" })

-- 只使用系统已有的解析器和查询。没有解析器时沿用 ftplugin 和语法高亮。
on("FileType", function(ev)
  if vim.bo[ev.buf].buftype ~= "" or ev.match == "bigfile" then
    return
  end
  local lang = vim.treesitter.language.get_lang(ev.match)
  if lang and vim.treesitter.language.add(lang) and vim.treesitter.query.get(lang, "highlights") then
    vim.treesitter.start(ev.buf, lang)
  end
end)

on("TextYankPost", function()
  vim.hl.hl_op()
end)
on("FocusGained", function()
  vim.cmd.checktime()
end)
on("BufReadPost", function(ev)
  if vim.bo[ev.buf].filetype == "gitcommit" then
    return
  end
  local pos = vim.api.nvim_buf_get_mark(ev.buf, '"')
  if pos[1] > 0 and pos[1] <= vim.api.nvim_buf_line_count(ev.buf) then
    vim.api.nvim_win_set_cursor(0, pos)
  end
end)
on("BufWritePre", function(ev)
  if not ev.match:match("^%w+://") and vim.bo[ev.buf].buftype == "" then
    vim.fn.mkdir(vim.fs.dirname(ev.match), "p")
  end
end)
