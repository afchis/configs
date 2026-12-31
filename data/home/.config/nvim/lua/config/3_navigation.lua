-- File and git navigation (analogue of old/3_navigation.git.vim).
local map = vim.keymap.set

-- -------------------------------------------------------------
-- --------------------=== File tree ===------------------------
-- -------------------------------------------------------------
-- Was: NERDTree. Now built-in netrw.
map("n", "<C-t>", "<Cmd>Lexplore<CR>")          -- open/close the tree on the left
map("n", "<C-f>", "<Cmd>Explore<CR>")           -- open the current file's directory

-- -------------------------------------------------------------
-- --------------------=== Fuzzy finder ===---------------------
-- -------------------------------------------------------------
-- Needs fzf and ripgrep installed. Was: fzf.vim.
require("fzf-lua").setup({
  fzf_opts = { ["--layout"] = "reverse" },
})

map("n", "<leader>ff", "<Cmd>FzfLua files<CR>")       -- files
map("n", "<leader>fg", "<Cmd>FzfLua live_grep<CR>")   -- search contents
map("n", "<leader>fb", "<Cmd>FzfLua buffers<CR>")     -- buffers
map("n", "<leader>fc", "<Cmd>FzfLua git_commits<CR>") -- commits

-- -------------------------------------------------------------
-- ------------------=== Tmux navigator ===---------------------
-- -------------------------------------------------------------
-- vim-tmux-navigator sets up Ctrl-h/j/k/l (and Ctrl-\)
-- to move between Neovim windows and tmux panes.
