-- File and git navigation (analogue of old/3_navigation.git.vim).
local map = vim.keymap.set

-- -------------------------------------------------------------
-- --------------------=== File tree ===------------------------
-- -------------------------------------------------------------
-- Was: NERDTree. Now nvim-tree.lua (netrw is disabled in plugins.lua).
-- Dotfiles are shown by default, like NERDTreeShowHidden = 1 in old.
require("nvim-tree").setup({
  -- A custom on_attach replaces the plugin's one, so call it first:
  -- it sets the default tree mappings (Enter, a, d, ...).
  on_attach = function(bufnr)
    require("nvim-tree.api").config.mappings.default_on_attach(bufnr)
    -- nvim-tree maps <C-t> inside its buffer to "open in new tab";
    -- drop that local mapping so the global toggle below works everywhere.
    pcall(vim.keymap.del, "n", "<C-t>", { buffer = bufnr })
  end,
})

map("n", "<C-t>", function()                    -- toggle the tree on the left
  require("nvim-tree.api").tree.toggle({ focus = true })
end)

map("n", "<C-f>", function()                    -- reveal the current file in the tree
  require("nvim-tree.api").tree.find_file({ open = true, focus = true })
end)

-- -------------------------------------------------------------
-- --------------------=== Fuzzy finder ===---------------------
-- -------------------------------------------------------------
-- Needs fzf and ripgrep installed. Was: fzf.vim.
require("fzf-lua").setup({
  fzf_opts = { ["--layout"] = "reverse" },
})

map("n", "<leader>ff", "<Cmd>FzfLua files<CR>")       -- files
map("n", "<leader>fg", "<Cmd>FzfLua live_grep<CR>")   -- search contents
map("n", "<leader>fb", "<Cmd>FzfLua buffers<CR>")     -- buffers
map("n", "<leader>fc", "<Cmd>FzfLua git_commits<CR>") -- commits

-- -------------------------------------------------------------
-- ------------------=== Tmux navigator ===---------------------
-- -------------------------------------------------------------
-- vim-tmux-navigator sets up Ctrl-h/j/k/l (and Ctrl-\)
-- to move between Neovim windows and tmux panes.
