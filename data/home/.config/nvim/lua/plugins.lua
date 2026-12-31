-- Plugin list. Settings live in lua/config/1_visual, 2_base_utils,
-- 3_navigation, 4_ide, same layout as in old.

return {
  -- --------------------------------------------------------
  -- ---------------------=== Visual ===---------------------
  -- --------------------------------------------------------
  { "ellisonleao/gruvbox.nvim", priority = 1000 }, -- colorscheme (working choice, not final)
  { "nvim-tree/nvim-web-devicons" },               -- icons (was: vim-devicons)
  { "nvim-lualine/lualine.nvim", dependencies = { "nvim-tree/nvim-web-devicons" } }, -- was: vim-airline

  -- --------------------------------------------------------
  -- -------------------=== Base utils ===-------------------
  -- --------------------------------------------------------
  { "kylechui/nvim-surround", version = "*" }, -- was: vim-surround
  -- commentary and floaterm are not needed: built-in gcc and :terminal

  -- --------------------------------------------------------
  -- ------------=== Code/project navigation ===-------------
  -- --------------------------------------------------------
  { "ibhagwan/fzf-lua", dependencies = { "nvim-tree/nvim-web-devicons" } }, -- was: fzf.vim
  { "christoomey/vim-tmux-navigator" }, -- Ctrl-hjkl between Neovim windows and tmux panes
  -- nerdtree is not needed: built-in netrw (:Lexplore)

  -- --------------------------------------------------------
  -- -------------------=== IDE tools ===--------------------
  -- --------------------------------------------------------
  { "saghen/blink.cmp", version = "*" }, -- was: asyncomplete.vim (LSP is built-in)
  { "mfussenegger/nvim-lint" },          -- was: ALE (the linter itself is ruff)
}
