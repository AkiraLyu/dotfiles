vim.diagnostic.config({
  severity_sort = true,
  underline = true,
  virtual_text = { source = "if_many", spacing = 4, prefix = "●" },
})

local function pick(source, fallback)
  return function()
    if _G.Snacks then
      Snacks.picker[source]()
    else
      fallback()
    end
  end
end

local function switch_header()
  local buf = vim.api.nvim_get_current_buf()
  local client = vim.lsp.get_clients({ bufnr = buf, name = "clangd" })[1]
  if not client then
    return
  end
  client:request("textDocument/switchSourceHeader", vim.lsp.util.make_text_document_params(buf), function(err, uri)
    if err or not uri or uri == "" then
      vim.notify(err and err.message or "找不到对应文件", vim.log.levels.WARN)
    elseif vim.api.nvim_get_current_buf() == buf then
      vim.cmd.edit(vim.fn.fnameescape(vim.uri_to_fname(uri)))
    end
  end, buf)
end

local function format()
  vim.lsp.buf.format({ timeout_ms = 3000 })
end

local function toggle_hints()
  local filter = { bufnr = 0 }
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
end

local lsp = vim.lsp.buf
-- stylua: ignore
local bindings = {
  { "gd", "textDocument/definition", pick("lsp_definitions", lsp.definition), "跳到定义" },
  { "gr", "textDocument/references", pick("lsp_references", lsp.references), "查找引用" },
  { "gI", "textDocument/implementation", pick("lsp_implementations", lsp.implementation), "查找实现" },
  { "gy", "textDocument/typeDefinition", pick("lsp_type_definitions", lsp.type_definition), "类型定义" },
  { "gD", "textDocument/declaration", lsp.declaration, "跳到声明" },
  { "K", "textDocument/hover", function() lsp.hover() end, "悬浮文档" },
  { "gK", "textDocument/signatureHelp", function() lsp.signature_help() end, "函数签名" },
  { "<leader>ss", "textDocument/documentSymbol", pick("lsp_symbols", lsp.document_symbol), "文件符号" },
  { "<leader>sS", "workspace/symbol", pick("lsp_workspace_symbols", lsp.workspace_symbol), "工作区符号" },
  { "<leader>cr", "textDocument/rename", lsp.rename, "重命名" },
  { "<leader>ca", "textDocument/codeAction", lsp.code_action, "代码动作" },
  { "<leader>ca", "textDocument/codeAction", lsp.code_action, "代码动作", "x" },
  { "<leader>cf", "textDocument/formatting", format, "格式化" },
  { "<leader>ch", "textDocument/switchSourceHeader", switch_header, "切换源文件和头文件" },
  { "<leader>uh", "textDocument/inlayHint", toggle_hints, "切换嵌入提示" },
}

local function refresh_keys(buf, leaving)
  local clients = vim.lsp.get_clients({ bufnr = buf })
  vim.api.nvim_buf_call(buf, function()
    for _, binding in ipairs(bindings) do
      local key, method, action, desc, mode = unpack(binding)
      mode = mode or "n"
      local supported = vim.iter(clients):any(function(client)
        if client.id == leaving then
          return false
        end
        -- 非标准方法不会被 supports_method 排除。
        if method == "textDocument/switchSourceHeader" then
          return client.name == "clangd"
        end
        return client:supports_method(method, buf)
      end)
      local current = vim.fn.maparg(key, mode, false, true)
      if supported and current.callback ~= action then
        vim.keymap.set(mode, key, action, { buffer = buf, desc = desc })
      elseif not supported and current.buffer == 1 and current.callback == action then
        vim.keymap.del(mode, key, { buffer = buf })
      end
    end
  end)
end

vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
  group = vim.api.nvim_create_augroup("NativeLsp", { clear = true }),
  callback = function(ev)
    if ev.event == "LspDetach" then
      -- 事件触发时，正在离开的客户端仍在缓冲区的客户端列表中。
      refresh_keys(ev.buf, ev.data.client_id)
      return
    end
    refresh_keys(ev.buf)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if client:supports_method("textDocument/inlayHint", ev.buf) then
      vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
    end
    if client:supports_method("textDocument/foldingRange", ev.buf) then
      for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
        vim.wo[win][0].foldmethod = "expr"
        vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
      end
    end
  end,
})

-- 在原生处理器更新动态能力后，重新检查该客户端已连接的缓冲区。
local handlers = {}
for _, method in ipairs({ "client/registerCapability", "client/unregisterCapability" }) do
  local default_handler = vim.lsp.handlers[method]
  handlers[method] = function(err, params, ctx)
    local result, response_err = default_handler(err, params, ctx)
    local client = vim.lsp.get_client_by_id(ctx.client_id)
    if client and not response_err then
      for buf in pairs(client.attached_buffers) do
        refresh_keys(buf)
      end
    end
    return result, response_err
  end
end

for _, name in ipairs({ "clangd", "rust_analyzer", "digestif", "jsonls", "pyright" }) do
  vim.lsp.config(name, { handlers = handlers })
  local cmd = vim.lsp.config[name].cmd[1]
  if vim.fn.executable(cmd) == 1 then
    vim.lsp.enable(name)
  else
    vim.notify("未找到系统语言服务器 " .. cmd, vim.log.levels.WARN)
  end
end
