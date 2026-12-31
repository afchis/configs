-- Плагины для init.lua. Минимальный набор под прежний workflow:
-- тема, статусная строка, иконки, дополнение, линтер, surround, поиск файлов.
-- Менеджер — lazy.nvim (подключается в init.lua).

return {
  -- Тема. Сейчас gruvbox как рабочий вариант; Tokyo Night и другие
  -- можно добавить позже, тема пока не закреплена.
  {
    "ellisonleao/gruvbox.nvim",
    priority = 1000,
    lazy = false,
    opts = { contrast = "hard" },
    config = function(_, opts)
      require("gruvbox").setup(opts)
      vim.cmd.colorscheme("gruvbox")
    end,
  },

  -- Иконки файлов и типов (аналог vim-devicons). Нужен Nerd Font в терминале.
  {
    "nvim-tree/nvim-web-devicons",
    lazy = false,
  },

  -- Статусная строка (аналог vim-airline).
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        theme = "gruvbox",
        globalstatus = true,
        icons_enabled = true,
      },
    },
  },

  -- Автодополнение и snippets/LSP-интеграция (аналог asyncomplete).
  -- Требует Neovim 0.11+. Источники по умолчанию: lsp, path, buffer, snippets.
  {
    "saghen/blink.cmp",
    version = "*",
    opts = {
      keymap = { preset = "default" }, -- <C-y> принять, <C-e> скрыть; Tab не ломается
      completion = {
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
      },
      sources = {
        default = { "lsp", "path", "buffer", "snippets" },
      },
      signature = { enabled = true },
    },
  },

  -- Линтер: запускает внешние утилиты (ruff) и отдаёт результат в diagnostics.
  -- nvim-lint не содержит линтеров, только оркестрирует их.
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPost", "BufNewFile", "InsertLeave" },
    config = function()
      local lint = require("lint")
      lint.linters_by_ft = {
        python = { "ruff" },
      }
      vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
        callback = function()
          lint.try_lint()
        end,
      })
    end,
  },

  -- Surround: ys/cs/ds (аналог vim-surround).
  {
    "kylechui/nvim-surround",
    version = "*",
    event = "VeryLazy",
    opts = {},
  },

  -- Нечёткий поиск (аналог fzf.vim). Нужны fzf и ripgrep в системе.
  {
    "ibhagwan/fzf-lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {},
    keys = {
      { "<leader>ff", function() require("fzf-lua").files() end, desc = "Files" },
      { "<leader>fg", function() require("fzf-lua").live_grep() end, desc = "Live grep" },
      { "<leader>fb", function() require("fzf-lua").buffers() end, desc = "Buffers" },
      { "<leader>fc", function() require("fzf-lua").git_commits() end, desc = "Git commits" },
    },
  },
}
