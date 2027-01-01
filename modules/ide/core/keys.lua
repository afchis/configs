-- Generic IDE keymaps.
local map = vim.keymap.set

map("n", "<leader>f", function()
  local bufnr = vim.api.nvim_get_current_buf()
  local clients = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    if client:supports_method("textDocument/formatting") then
      clients[#clients + 1] = client.id
    end
  end
  if #clients == 0 then
    vim.notify("No LSP formatting client for this buffer", vim.log.levels.WARN)
    return
  end
  vim.lsp.buf.format({
    bufnr = bufnr,
    async = true,
    filter = function(client)
      return vim.tbl_contains(clients, client.id)
    end,
  })
end, { desc = "Format buffer with LSP" })
