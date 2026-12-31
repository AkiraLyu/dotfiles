return {
  cmd = {
    "/usr/bin/clangd",
    "--log=error",
    "--background-index",
    "--clang-tidy",
    "--header-insertion=iwyu",
    "--completion-style=detailed",
    "--function-arg-placeholders=true",
    "--fallback-style=llvm",
  },
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
  root_markers = {
    { ".clangd", "compile_commands.json", "compile_flags.txt" },
    { ".git", "CMakeLists.txt", "Makefile", "meson.build", "build.ninja", "configure.ac" },
  },
  init_options = { usePlaceholders = true, completeUnimported = true, clangdFileStatus = true },
}
