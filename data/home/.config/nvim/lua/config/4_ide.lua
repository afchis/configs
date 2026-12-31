-- IDE: LSP, дополнение и линтер (аналог old/4_ide.vim).
local map = vim.keymap.set

-- -------------------------------------------------------------
-- ---------------------=== LSP config ===----------------------
-- -------------------------------------------------------------
-- Было: vim-lsp. Теперь встроенный LSP, нужно: pip install python-lsp-server
vim.lsp.config("pylsp", {
  cmd = { "pylsp" },
  filetypes = { "python" },
  settings = {
    pylsp = {
      plugins = {
        -- Проверки отданы ruff (nvim-lint), чтобы не было дублей:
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

-- Клавиши, когда сервер подключился к файлу:
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local b = { buffer = args.buf }
    map("n", "gd", vim.lsp.buf.definition, b)       -- определение
    map("n", "gi", vim.lsp.buf.implementation, b)   -- реализация
    map("n", "gr", vim.lsp.buf.references, b)       -- ссылки
    map("n", "K", vim.lsp.buf.hover, b)             -- подсказка
    map("n", "<leader>rn", vim.lsp.buf.rename, b)   -- переименовать
    map("n", "<leader>ca", vim.lsp.buf.code_action, b)
  end,
})

-- -------------------------------------------------------------
-- ------------------=== Completion ===-------------------------
-- -------------------------------------------------------------
-- Было: asyncomplete.vim. blink.cmp: <C-y> принять, <C-e> скрыть.
require("blink.cmp").setup({
  keymap = { preset = "default" },
  completion = { documentation = { auto_show = true, auto_show_delay_ms = 200 } },
  sources = { default = { "lsp", "path", "buffer", "snippets" } },
  signature = { enabled = true },
})

-- -------------------------------------------------------------
-- --------------------=== Linter config ===--------------------
-- -------------------------------------------------------------
-- Было: ALE. Теперь nvim-lint запускает ruff, нужно: pip install ruff
local lint = require("lint")
lint.linters_by_ft = {
  python = { "ruff" },
}
vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
  callback = function() lint.try_lint() end,
})

-- Как показывать диагностики (общее для линтера и LSP):
vim.diagnostic.config({
  virtual_text = true,
  signs = true,
  underline = true,
  update_in_insert = false,
  float = { border = "rounded" },
})
map("n", "[d", vim.diagnostic.goto_prev)
map("n", "]d", vim.diagnostic.goto_next)
map("n", "gl", vim.diagnostic.open_float)
