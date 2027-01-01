-- Generic LSP keymaps shared by all language modules.
-- Most LSP keys are built into Neovim 0.11: K hover, grn rename,
-- gra code action, grr references, gri implementation, grt type definition,
-- gO symbols, [d / ]d diagnostics, <C-w>d diagnostic float.
local map = vim.keymap.set

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    -- "gd" is added explicitly: it otherwise goes through tagfunc.
    map("n", "gd", vim.lsp.buf.definition, { buffer = args.buf })
  end,
})

-- How diagnostics are displayed (shared by the linter and LSP):
vim.diagnostic.config({
  virtual_text = true,
  signs = true,
  underline = true,
  update_in_insert = false,
  float = { border = "rounded" },
})
