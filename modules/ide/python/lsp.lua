-- Python language server and linter.
vim.lsp.config("pylsp", {
  cmd = { "pylsp" },
  filetypes = { "python" },
  -- Without root markers pylsp starts in single-file mode,
  -- without project files and cross-file references.
  root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" },
  settings = {
    pylsp = {
      plugins = {
        -- Linting is handled by ruff (nvim-lint) to avoid duplicates:
        pyflakes = { enabled = false },
        pycodestyle = { enabled = false },
        mccabe = { enabled = false },
        pylint = { enabled = false },
        ruff = { enabled = false },
      },
    },
  },
})
vim.lsp.enable("pylsp")

local ok, lint = pcall(require, "lint")
if ok then
  lint.linters_by_ft.python = { "ruff" }
end
