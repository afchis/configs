-- C/C++ language server (clangd). Lightweight: clangd only, no build runner.
vim.lsp.config("clangd", {
  cmd = { "clangd", "--background-index" },
  filetypes = { "c", "cpp" },
  root_markers = {
    "compile_commands.json",
    "compile_flags.txt",
    "CMakeLists.txt",
    "meson.build",
    ".git",
  },
})
vim.lsp.enable("clangd")
