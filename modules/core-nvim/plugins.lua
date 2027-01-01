-- Base plugin specifications.
return {
  { "christoomey/vim-tmux-navigator" }, -- Ctrl-hjkl between Neovim windows and tmux panes

  { "kylechui/nvim-surround", version = "*" }, -- was: vim-surround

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
}
