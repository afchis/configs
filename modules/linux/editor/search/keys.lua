-- Search and file tree keymaps.
local map = vim.keymap.set

-- File tree.
map("n", "<C-t>", "<Cmd>NvimTreeToggle<CR>", { desc = "Toggle file tree" })

-- Fuzzy finder.
map("n", "<C-f>", "<Cmd>FzfLua files<CR>", { desc = "Find files" })
map("n", "<leader>ff", "<Cmd>FzfLua files<CR>", { desc = "Find files" })
map("n", "<leader>fg", "<Cmd>FzfLua live_grep<CR>", { desc = "Live grep" })
map("n", "<leader>fb", "<Cmd>FzfLua buffers<CR>", { desc = "Find buffers" })
map("n", "<leader>fc", "<Cmd>FzfLua git_commits<CR>", { desc = "Find git commits" })
