-- Interface keymaps.
local map = vim.keymap.set

map("n", "<leader>aw", function()
  vim.g.minianimate_disable = not vim.g.minianimate_disable
  vim.notify("Window animations: " .. (vim.g.minianimate_disable and "off" or "on"))
end, { desc = "Toggle window animations" })
