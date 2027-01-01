-- Interface settings: colorscheme, statusline and window behavior.
require("gruvbox").setup({ contrast = "hard" })
vim.cmd.colorscheme("gruvbox")

require("lualine").setup({
  options = {
    theme = "gruvbox",
    globalstatus = true,
    icons_enabled = true, -- needs a Nerd Font in the terminal
  },
})

require("modules.ui.windows")
