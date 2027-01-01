-- Search and file navigation plugins.
return {
  { "ibhagwan/fzf-lua" }, -- was: fzf.vim
  {
    "nvim-tree/nvim-tree.lua",
    init = function()
      -- Disable netrw: nvim-tree replaces it.
      vim.g.loaded_netrw = 1
      vim.g.loaded_netrwPlugin = 1
    end,
  },
}
