-- Общие опции и клавиши (аналог old/0_general.vim).
local opt = vim.opt
local map = vim.keymap.set

vim.g.mapleader = "\\" -- как раньше: leader — обратный слэш

opt.number = true
opt.mouse = "a"
opt.termguicolors = true
opt.colorcolumn = "80"
opt.backup = false
opt.writebackup = false
opt.swapfile = false
opt.undofile = true
opt.splitright = true
opt.autoindent = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smarttab = true
opt.clipboard = "unnamedplus" -- в WSL нужен win32yank или wl-clipboard
opt.foldmethod = "indent"
opt.foldlevel = 99
opt.updatetime = 200

-- Быстрее срабатывание клавиш в режиме вставки
vim.api.nvim_create_autocmd("InsertEnter", { command = "setlocal timeoutlen=100" })
vim.api.nvim_create_autocmd("InsertLeave", { command = "setlocal timeoutlen=1000" })

-- -------------------------------------------------------------
-- ----------------------=== HotKeys ===------------------------
-- -------------------------------------------------------------
-- Выход в обычный режим:
map("i", "jk", "<Esc>")
map("i", "kj", "<Esc>")

-- Складывание по пробелу:
map("n", "<space>", "za")

-- Переход между окнами: Ctrl-h/j/k/l
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")

-- Номера строк:
map("n", "<leader>nn", "<Cmd>set nu!<CR>")
map("n", "<leader>nr", "<Cmd>set rnu!<CR>")
map("n", "<leader>na", "<Cmd>set nu rnu<CR>")
map("n", "<leader>nq", "<Cmd>set nonu nornu<CR>")

-- Курсорная строка и колонка:
map("n", "<leader>cl", "<Cmd>set cursorline!<CR>")
map("n", "<leader>cc", "<Cmd>set cursorcolumn!<CR>")
