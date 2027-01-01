-- Plugin list. Settings live in lua/config/1_visual, 2_base_utils,
-- 3_navigation, 4_ide, same layout as in old.

return {
  -- --------------------------------------------------------
  -- ---------------------=== Visual ===---------------------
  -- --------------------------------------------------------
  { "ellisonleao/gruvbox.nvim", priority = 1000 }, -- colorscheme (working choice, not final)
  { "nvim-tree/nvim-web-devicons" },               -- icons (was: vim-devicons)
  { "nvim-lualine/lualine.nvim", dependencies = { "nvim-tree/nvim-web-devicons" } }, -- was: vim-airline
  { "nvim-mini/mini.animate", version = "*" },     -- optional window animations (off by default)

  -- --------------------------------------------------------
  -- -------------------=== Base utils ===-------------------
  -- --------------------------------------------------------
  { "kylechui/nvim-surround", version = "*" }, -- was: vim-surround
  -- commentary is not needed: built-in gcc
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      terminal = {
        win = {
          position = "float",
          width = 0.8,
          height = 0.8,
          border = "rounded",
          title = " Terminal ",
          title_pos = "center",
          wo = { winblend = 10 },
          -- keep our single-<Esc> mapping instead of double-<Esc>
          keys = { term_normal = false },
        },
      },
    },
  }, -- floating terminal (was: vim-floaterm)

  -- --------------------------------------------------------
  -- ------------=== Code/project navigation ===-------------
  -- --------------------------------------------------------
  { "ibhagwan/fzf-lua", dependencies = { "nvim-tree/nvim-web-devicons" } }, -- was: fzf.vim
  { "christoomey/vim-tmux-navigator" }, -- Ctrl-hjkl between Neovim windows and tmux panes
  { "nvim-tree/nvim-tree.lua", dependencies = { "nvim-tree/nvim-web-devicons" },
    init = function()
      -- Disable netrw: nvim-tree replaces it.
      vim.g.loaded_netrw = 1
      vim.g.loaded_netrwPlugin = 1
    end },

  -- --------------------------------------------------------
  -- -------------------=== IDE tools ===--------------------
  -- --------------------------------------------------------
  { "saghen/blink.cmp", version = "*" }, -- was: asyncomplete.vim (LSP is built-in)
  { "mfussenegger/nvim-lint" },          -- was: ALE (the linter itself is ruff)
}
