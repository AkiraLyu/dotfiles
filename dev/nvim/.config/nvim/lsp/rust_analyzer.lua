return {
  cmd = { "/usr/bin/rust-analyzer" },
  filetypes = { "rust" },
  root_dir = function(buf, on_dir)
    local root = vim.fs.root(buf, { "Cargo.toml", "rust-project.json" })
    if not root or not vim.uv.fs_stat(root .. "/Cargo.toml") or vim.fn.executable("cargo") == 0 then
      on_dir(root or vim.fs.root(buf, ".git") or vim.fs.dirname(vim.api.nvim_buf_get_name(buf)))
      return
    end

    -- 从成员 crate 启动时，多个缓冲区共用工作区的 rust-analyzer。
    vim.system(
      { "cargo", "locate-project", "--workspace", "--message-format", "plain" },
      { cwd = root, text = true },
      vim.schedule_wrap(function(result)
        if not vim.api.nvim_buf_is_valid(buf) then
          return
        end
        local manifest = vim.trim(result.stdout or "")
        on_dir(result.code == 0 and manifest ~= "" and vim.fs.dirname(manifest) or root)
      end)
    )
  end,
  settings = {
    ["rust-analyzer"] = {
      cargo = { allFeatures = true, buildScripts = { enable = true } },
      procMacro = { enable = true },
      checkOnSave = true,
    },
  },
}
