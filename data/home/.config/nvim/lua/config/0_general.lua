-- General options and hotkeys (analogue of old/0_general.vim).
local opt = vim.opt
local map = vim.keymap.set

vim.g.mapleader = "\\" -- as before: leader is backslash

opt.number = true
opt.mouse = "a"
opt.termguicolors = true
opt.colorcolumn = "80"
opt.wrap = false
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
opt.clipboard = "unnamedplus" -- in WSL needs win32yank or wl-clipboard
opt.foldmethod = "indent"
opt.foldlevel = 99
opt.updatetime = 200

-- Faster key response in insert mode
vim.api.nvim_create_autocmd("InsertEnter", { command = "setlocal timeoutlen=100" })
vim.api.nvim_create_autocmd("InsertLeave", { command = "setlocal timeoutlen=1000" })

-- -------------------------------------------------------------
-- ----------------------=== HotKeys ===------------------------
-- -------------------------------------------------------------
-- Back to normal mode:
map("i", "jk", "<Esc>")
map("i", "kj", "<Esc>")

-- Toggle fold with spacebar:
map("n", "<space>", "za")

-- Line numbers:
map("n", "<leader>nn", "<Cmd>set nu!<CR>")
map("n", "<leader>nr", "<Cmd>set rnu!<CR>")
map("n", "<leader>na", "<Cmd>set nu rnu<CR>")
map("n", "<leader>nq", "<Cmd>set nonu nornu<CR>")

-- Cursor line and column:
map("n", "<leader>cl", "<Cmd>set cursorline!<CR>")
map("n", "<leader>cc", "<Cmd>set cursorcolumn!<CR>")
