-- IDE: LSP, completion and linter (analogue of old/4_ide.vim).
local map = vim.keymap.set

-- -------------------------------------------------------------
-- ---------------------=== LSP config ===----------------------
-- -------------------------------------------------------------
-- Was: vim-lsp. Now built-in LSP; needs: pip install python-lsp-server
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

-- Most LSP keys are built-in since Neovim 0.11: K hover, grn rename,
-- gra code action, grr references, gri implementation, grt type definition,
-- gO symbols, [d / ]d diagnostics, <C-w>d diagnostic float.
-- Only "gd" is added: definition (goes through tagfunc otherwise).
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    map("n", "gd", vim.lsp.buf.definition, { buffer = args.buf })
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
