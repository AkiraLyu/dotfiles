require("blink.cmp").setup({
  -- 使用插件内置的 Lua 匹配器，不额外下载预编译动态库。
  fuzzy = { implementation = "lua", prebuilt_binaries = { download = false } },
  snippets = { preset = "default" },
  sources = {
    default = { "lsp", "path", "snippets", "buffer" },
    providers = {
      lsp = { min_keyword_length = 1 },
      path = { min_keyword_length = 0 },
      snippets = { min_keyword_length = 1, opts = { friendly_snippets = false } },
      buffer = { min_keyword_length = 1, max_items = 5 },
    },
  },
  completion = {
    accept = { auto_brackets = { enabled = true } },
    list = { selection = { preselect = true, auto_insert = true } },
    documentation = { auto_show = true, auto_show_delay_ms = 250, window = { border = "rounded" } },
    menu = {
      border = "rounded",
      draw = { columns = { { "kind_icon", "label", gap = 1 }, { "kind" } } },
    },
  },
  signature = { enabled = true, window = { border = "rounded" } },
  keymap = {
    preset = "enter",
    ["<C-e>"] = { "hide", "fallback" },
    ["<C-y>"] = { "select_and_accept", "fallback" },
    ["<S-Tab>"] = { "select_next", "snippet_forward", "fallback" },
    ["<C-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
    ["<C-Up>"] = { "scroll_documentation_up", "fallback" },
    ["<C-Down>"] = { "scroll_documentation_down", "fallback" },
  },
  cmdline = {
    enabled = true,
    keymap = { preset = "cmdline", ["<Left>"] = false, ["<Right>"] = false },
    completion = {
      menu = {
        auto_show = function()
          return vim.fn.getcmdtype() == ":"
        end,
      },
      list = { selection = { preselect = false } },
    },
  },
})
