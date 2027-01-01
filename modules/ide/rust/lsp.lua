-- Rust language server and rustfmt integration.
-- Diagnostics on save come from clippy instead of plain `cargo check`,
-- so no separate nvim-lint linter is needed for Rust.
vim.lsp.config("rust_analyzer", {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
  root_markers = { "Cargo.toml", "rust-project.json", ".git" },
  settings = {
    ["rust-analyzer"] = {
      check = { command = "clippy" },
      cargo = { buildScripts = { enable = true } },
      procMacro = { enable = true },
    },
  },
})
vim.lsp.enable("rust_analyzer")

-- Format on save with rustfmt through rust-analyzer.
-- Only for Rust; other languages still have no format-on-save.
local rust_fmt = vim.api.nvim_create_augroup("RustFormatOnSave", { clear = true })
vim.api.nvim_create_autocmd("LspAttach", {
  group = rust_fmt,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name ~= "rust_analyzer" then
      return
    end
    vim.api.nvim_clear_autocmds({ group = rust_fmt, buffer = args.buf })
    vim.api.nvim_create_autocmd("BufWritePre", {
      group = rust_fmt,
      buffer = args.buf,
      callback = function()
        vim.lsp.buf.format({ bufnr = args.buf, id = client.id, timeout_ms = 2000 })
      end,
    })
  end,
})

-- Rust buffers: rustfmt wraps at 100 columns, so move the ruler there.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "rust",
  callback = function()
    vim.opt_local.colorcolumn = "100"
  end,
})
