-- Generic IDE settings: completion, linting and diagnostics.

-- Was: asyncomplete.vim. blink.cmp: <C-y> accept, <C-e> hide.
require("blink.cmp").setup({
  keymap = { preset = "default" },
  completion = { documentation = { auto_show = true, auto_show_delay_ms = 200 } },
  sources = { default = { "lsp", "path", "buffer", "snippets" } },
  signature = { enabled = true },
})

-- Linters are enabled by language modules (for example, ruff for Python).
local lint = require("lint")
lint.linters_by_ft = {}

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
  callback = function()
    lint.try_lint()
  end,
})
