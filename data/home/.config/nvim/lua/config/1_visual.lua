-- Appearance (analogue of old/1_visual.vim).

-- -------------------------------------------------------------
-- ---------------------=== ColorSheme ===----------------------
-- -------------------------------------------------------------
-- gruvbox for now; Tokyo Night and others are being reviewed one by one.
require("gruvbox").setup({ contrast = "hard" })
vim.cmd.colorscheme("gruvbox")

-- -------------------------------------------------------------
-- -----------------------=== Lualine ===-----------------------
-- -------------------------------------------------------------
-- Was: vim-airline. Lualine ships its own "gruvbox" theme.
require("lualine").setup({
  options = {
    theme = "gruvbox",
    globalstatus = true,
    icons_enabled = true, -- needs a Nerd Font in the terminal
  },
})
