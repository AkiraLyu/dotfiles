vim.diagnostic.config({
  severity_sort = true,
  underline = true,
  virtual_text = { source = "if_many", spacing = 4, prefix = "●" },
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("NativeLsp", { clear = true }),
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    local function map(key, action, desc)
      vim.keymap.set("n", key, action, { buffer = ev.buf, desc = desc })
    end
    local function pick(source, fallback)
      return function()
        if _G.Snacks then
          Snacks.picker[source]()
        else
          fallback()
        end
      end
    end

    map("gd", pick("lsp_definitions", vim.lsp.buf.definition), "跳到定义")
    map("gr", pick("lsp_references", vim.lsp.buf.references), "查找引用")
    map("gI", pick("lsp_implementations", vim.lsp.buf.implementation), "查找实现")
    map("gy", pick("lsp_type_definitions", vim.lsp.buf.type_definition), "类型定义")
    map("gD", vim.lsp.buf.declaration, "跳到声明")
    map("K", vim.lsp.buf.hover, "悬浮文档")
    map("gK", vim.lsp.buf.signature_help, "函数签名")
    map("<leader>ss", pick("lsp_symbols", vim.lsp.buf.document_symbol), "文件符号")
    map("<leader>sS", pick("lsp_workspace_symbols", vim.lsp.buf.workspace_symbol), "工作区符号")
    map("<leader>cr", vim.lsp.buf.rename, "重命名")
    vim.keymap.set({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { buffer = ev.buf, desc = "代码动作" })
    map("<leader>cf", function()
      vim.lsp.buf.format({ bufnr = ev.buf, timeout_ms = 3000 })
    end, "格式化")

    if client:supports_method("textDocument/inlayHint", ev.buf) then
      vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
    end
    if client:supports_method("textDocument/foldingRange", ev.buf) then
      for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
        vim.wo[win][0].foldmethod = "expr"
        vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
      end
    end
    if client.name == "clangd" then
      map("<leader>ch", function()
        client:request(
          "textDocument/switchSourceHeader",
          vim.lsp.util.make_text_document_params(ev.buf),
          function(err, uri)
            if err or not uri or uri == "" then
              vim.notify(err and err.message or "找不到对应文件", vim.log.levels.WARN)
            elseif vim.api.nvim_get_current_buf() == ev.buf then
              vim.cmd.edit(vim.fn.fnameescape(vim.uri_to_fname(uri)))
            end
          end,
          ev.buf
        )
      end, "切换源文件和头文件")
    end
  end,
})

for _, name in ipairs({ "clangd", "rust_analyzer" }) do
  local cmd = vim.lsp.config[name].cmd[1]
  if vim.fn.executable(cmd) == 1 then
    vim.lsp.enable(name)
  else
    vim.notify("未找到系统语言服务器 " .. cmd, vim.log.levels.WARN)
  end
end
