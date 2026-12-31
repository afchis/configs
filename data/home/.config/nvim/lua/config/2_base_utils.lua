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
-- Was: vim-floaterm. Now a plain :terminal.
-- <leader><Space> opens a terminal in a bottom split, <Esc> leaves it.
map("n", "<leader><space>", "<Cmd>new term://$SHELL<CR>")
map("t", "<Esc>", [[<C-\><C-n>]])
