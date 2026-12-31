-- IDE: LSP, completion and linter (analogue of old/4_ide.vim).
local map = vim.keymap.set

-- -------------------------------------------------------------
-- ---------------------=== LSP config ===----------------------
-- -------------------------------------------------------------
-- Was: vim-lsp. Now built-in LSP; needs: pip install python-lsp-server
vim.lsp.config("pylsp", {
  cmd = { "pylsp" },
  filetypes = { "python" },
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

-- Keys active once the server is attached to a buffer:
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local b = { buffer = args.buf }
    map("n", "gd", vim.lsp.buf.definition, b)       -- definition
    map("n", "gi", vim.lsp.buf.implementation, b)   -- implementation
    map("n", "gr", vim.lsp.buf.references, b)       -- references
    map("n", "K", vim.lsp.buf.hover, b)             -- hover
    map("n", "<leader>rn", vim.lsp.buf.rename, b)   -- rename
    map("n", "<leader>ca", vim.lsp.buf.code_action, b)
  end,
})

-- -------------------------------------------------------------
-- ------------------=== Completion ===-------------------------
-- -------------------------------------------------------------
-- Was: asyncomplete.vim. blink.cmp: <C-y> accept, <C-e> hide.
require("blink.cmp").setup({
  keymap = { preset = "default" },
  completion = { documentation = { auto_show = true, auto_show_delay_ms = 200 } },
  sources = { default = { "lsp", "path", "buffer", "snippets" } },
  signature = { enabled = true },
})

-- -------------------------------------------------------------
-- --------------------=== Linter config ===--------------------
-- -------------------------------------------------------------
-- Was: ALE. Now nvim-lint runs ruff; needs: pip install ruff
local lint = require("lint")
lint.linters_by_ft = {
  python = { "ruff" },
}
vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
  callback = function() lint.try_lint() end,
})

-- How diagnostics are displayed (shared by the linter and LSP):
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
