-- Interface plugins: colorscheme, statusline, icons and window animations.
return {
  { "ellisonleao/gruvbox.nvim", priority = 1000 }, -- colorscheme (working choice, not final)
  { "nvim-tree/nvim-web-devicons" },               -- icons
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
  }, -- statusline
  { "nvim-mini/mini.animate", version = "*" },      -- optional window animations (off by default)
}
