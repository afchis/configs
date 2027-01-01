-- Basic utilities (analogue of old/2_base_utils.vim).
local map = vim.keymap.set

-- -------------------------------------------------------------
-- -------------------=== Surround ===--------------------------
-- -------------------------------------------------------------
-- Was: vim-surround. Same commands: ys, cs, ds.
require("nvim-surround").setup()

-- -------------------------------------------------------------
-- -------------------=== Terminal ===--------------------------
-- -------------------------------------------------------------
-- Floating terminal over the editor (vim-floaterm), same settings
-- and keys as in old: <leader><Space> toggles, <leader>c opens a
-- new one, <leader>j / <leader>k switch between them.
vim.g.floaterm_width = 0.8
vim.g.floaterm_height = 0.8
vim.g.floaterm_autoclose = 1
vim.g.floaterm_autoinsert = 1
vim.g.floaterm_wintitle = 0
vim.g.floaterm_gitcommit = "floaterm"

-- Kill the floating terminal processes when quitting Neovim.
vim.api.nvim_create_autocmd("QuitPre", { command = "silent! FloatermKill" })

map("n", "<leader><space>", "<Cmd>FloatermToggle<CR>")
map("t", "<leader><space>", [[<C-\><C-n>:FloatermToggle<CR>]])
map("t", "<leader>c", [[<C-\><C-n>:FloatermNew<CR>]])
map("t", "<leader>j", [[<C-\><C-n>:FloatermNext<CR>]])
map("t", "<leader>k", [[<C-\><C-n>:FloatermPrev<CR>]])
map("t", "<Esc>", [[<C-\><C-n>]])
