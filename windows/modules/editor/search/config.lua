-- File tree and fuzzy finder settings.
local has_devicons = (pcall(require, "nvim-web-devicons"))

require("nvim-tree").setup({
  -- A custom on_attach replaces the plugin's one, so call it first:
  -- it sets the default tree mappings (Enter, a, d, ...).
  on_attach = function(bufnr)
    require("nvim-tree.api").config.mappings.default_on_attach(bufnr)
    -- nvim-tree maps <C-t> inside its buffer to "open in new tab";
    -- drop that local mapping so the global toggle below works everywhere.
    pcall(vim.keymap.del, "n", "<C-t>", { buffer = bufnr })
  end,
  -- libuv filesystem watchers are unreliable on native Windows; reload the
  -- tree explicitly or on focus instead.
  filesystem_watchers = { enable = false },
  renderer = {
    icons = {
      show = {
        file = has_devicons,
        folder = has_devicons,
        folder_arrow = true,
        git = has_devicons,
      },
    },
  },
})

require("fzf-lua").setup({
  fzf_opts = { ["--layout"] = "reverse" },
})
