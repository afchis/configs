-- Навигация по файлам и git (аналог old/3_navigation.git.vim).
local map = vim.keymap.set

-- -------------------------------------------------------------
-- --------------------=== File tree ===------------------------
-- -------------------------------------------------------------
-- Было: NERDTree. Теперь встроенный netrw.
map("n", "<C-t>", "<Cmd>Lexplore<CR>")          -- открыть/закрыть дерево слева
map("n", "<C-f>", "<Cmd>Explore<CR>")           -- открыть каталог текущего файла

-- -------------------------------------------------------------
-- --------------------=== Fuzzy finder ===---------------------
-- -------------------------------------------------------------
-- Нужны fzf и ripgrep в системе. Было: fzf.vim.
require("fzf-lua").setup({
  fzf_opts = { ["--layout"] = "reverse" },
})

map("n", "<leader>ff", "<Cmd>FzfLua files<CR>")       -- файлы
map("n", "<leader>fg", "<Cmd>FzfLua live_grep<CR>")   -- поиск по содержимому
map("n", "<leader>fb", "<Cmd>FzfLua buffers<CR>")     -- буферы
map("n", "<leader>fc", "<Cmd>FzfLua git_commits<CR>") -- коммиты
