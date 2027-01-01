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

-- Floating terminal: toggle, new, next, previous.
map("n", "<leader><space>", [[<Cmd>lua require("modules.core-nvim.terminal").toggle()<CR>]])
map("t", "<leader><space>", [[<C-\><C-n><Cmd>lua require("modules.core-nvim.terminal").toggle()<CR>]])
map("t", "<leader>c", [[<C-\><C-n><Cmd>lua require("modules.core-nvim.terminal").new()<CR>]])
map("t", "<leader>j", [[<C-\><C-n><Cmd>lua require("modules.core-nvim.terminal").next()<CR>]])
map("t", "<leader>k", [[<C-\><C-n><Cmd>lua require("modules.core-nvim.terminal").prev()<CR>]])
map("t", "<Esc>", [[<C-\><C-n>]])
