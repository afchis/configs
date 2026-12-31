-- Список плагинов. Настройки — в lua/config/1_visual, 2_base_utils,
-- 3_navigation, 4_ide, как это было устроено в old.

return {
  -- --------------------------------------------------------
  -- ---------------------=== Visual ===---------------------
  -- --------------------------------------------------------
  { "ellisonleao/gruvbox.nvim", priority = 1000 }, -- тема (рабочий вариант, не закреплена)
  { "nvim-tree/nvim-web-devicons" },               -- иконки (было: vim-devicons)
  { "nvim-lualine/lualine.nvim", dependencies = { "nvim-tree/nvim-web-devicons" } }, -- было: vim-airline

  -- --------------------------------------------------------
  -- -------------------=== Base utils ===-------------------
  -- --------------------------------------------------------
  { "kylechui/nvim-surround", version = "*" }, -- было: vim-surround
  -- commentary и floaterm не нужны: встроенные gcc и :terminal

  -- --------------------------------------------------------
  -- ------------=== Code/project navigation ===-------------
  -- --------------------------------------------------------
  { "ibhagwan/fzf-lua", dependencies = { "nvim-tree/nvim-web-devicons" } }, -- было: fzf.vim
  { "christoomey/vim-tmux-navigator" }, -- Ctrl-hjkl между окнами Neovim и панелями tmux
  -- nerdtree не нужен: встроенный netrw (:Lexplore)

  -- --------------------------------------------------------
  -- -------------------=== IDE tools ===--------------------
  -- --------------------------------------------------------
  { "saghen/blink.cmp", version = "*" }, -- было: asyncomplete.vim (LSP — встроенный)
  { "mfussenegger/nvim-lint" },          -- было: ALE (сам линтер — ruff)
}
