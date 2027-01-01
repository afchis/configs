-- Base Neovim keymaps.
local map = vim.keymap.set

-- Back to normal mode.
map("i", "jk", "<Esc>")
map("i", "kj", "<Esc>")

-- Toggle fold with spacebar.
map("n", "<space>", "za")

-- Line numbers.
map("n", "<leader>nn", "<Cmd>set nu!<CR>")
map("n", "<leader>nr", "<Cmd>set rnu!<CR>")
map("n", "<leader>na", "<Cmd>set nu rnu<CR>")
map("n", "<leader>nq", "<Cmd>set nonu nornu<CR>")

-- Cursor line and column.
map("n", "<leader>cl", "<Cmd>set cursorline!<CR>")
map("n", "<leader>cc", "<Cmd>set cursorcolumn!<CR>")

-- Focus windows with Ctrl-h/j/k/l or Ctrl-arrows.
local window_directions = {
  ["<C-h>"] = "h",
  ["<C-j>"] = "j",
  ["<C-k>"] = "k",
  ["<C-l>"] = "l",
  ["<C-Left>"] = "h",
  ["<C-Down>"] = "j",
  ["<C-Up>"] = "k",
  ["<C-Right>"] = "l",
}

for lhs, direction in pairs(window_directions) do
  map({ "n", "t" }, lhs, function()
    vim.cmd("wincmd " .. direction)
  end, { silent = true, desc = "Focus window " .. direction })
end

-- Floating terminal: toggle, new, next, previous.
map("n", "<leader><space>", [[<Cmd>lua require("modules.core-nvim.terminal").toggle()<CR>]])
map("t", "<leader><space>", [[<C-\><C-n><Cmd>lua require("modules.core-nvim.terminal").toggle()<CR>]])
map("t", "<leader>c", [[<C-\><C-n><Cmd>lua require("modules.core-nvim.terminal").new()<CR>]])
map("t", "<leader>j", [[<C-\><C-n><Cmd>lua require("modules.core-nvim.terminal").next()<CR>]])
map("t", "<leader>k", [[<C-\><C-n><Cmd>lua require("modules.core-nvim.terminal").prev()<CR>]])
map("t", "<Esc>", [[<C-\><C-n>]])
