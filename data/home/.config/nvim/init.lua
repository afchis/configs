-- Neovim: минимальная конфигурация под прежний workflow из Vim.
-- Требуется Neovim 0.11+ (в Ubuntu 26.04 из apt — 0.11.6).
-- Плагины перечислены в lua/plugins.lua, ставятся через lazy.nvim.

-- ---------------------------------------------------------------------------
-- Опции
-- ---------------------------------------------------------------------------
vim.g.mapleader = "\\" -- как в старом .vimrc: leader по умолчанию — обратный слэш

local opt = vim.opt
opt.number = true
opt.mouse = "a"
opt.termguicolors = true
opt.colorcolumn = "80"
opt.backup = false
opt.writebackup = false
opt.swapfile = false
opt.undofile = true
opt.splitright = true
opt.autoindent = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smarttab = true
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true
opt.incsearch = true
opt.foldmethod = "indent"
opt.foldlevel = 99
opt.updatetime = 200
opt.clipboard = "unnamedplus" -- в WSL нужен win32yank или wl-clipboard, см. README

-- ---------------------------------------------------------------------------
-- Клавиши (близко к прежнему .vimrc)
-- ---------------------------------------------------------------------------
local map = vim.keymap.set

-- jk/kj вместо Esc в режиме вставки
map("i", "jk", "<Esc>")
map("i", "kj", "<Esc>")

-- Пробел в обычном режиме складывает/раскрывает фолд (было <space> za)
map("n", "<space>", "za")

-- Переход между окнами Neovim: Ctrl-h/j/k/l (раньше это делал vim-tmux-navigator)
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")

-- Диагностики: [d / ]d — предыдущая/следующая, gl — текст ошибки
map("n", "[d", vim.diagnostic.goto_prev, { desc = "Prev diagnostic" })
map("n", "]d", vim.diagnostic.goto_next, { desc = "Next diagnostic" })
map("n", "gl", vim.diagnostic.open_float, { desc = "Show diagnostic" })

-- ---------------------------------------------------------------------------
-- lazy.nvim (менеджер плагинов): автозагрузка при первом запуске
-- ---------------------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins", {
  checker = { enabled = false }, -- без фоновых проверок обновлений
})

-- ---------------------------------------------------------------------------
-- Диагностики (общий вид для LSP и линтера)
-- ---------------------------------------------------------------------------
vim.diagnostic.config({
  virtual_text = true,
  signs = true,
  underline = true,
  update_in_insert = false,
  float = { border = "rounded" },
})

-- ---------------------------------------------------------------------------
-- LSP: только Python, сервер pylsp (ставится отдельно через pip, не плагином)
-- ---------------------------------------------------------------------------
vim.lsp.config("pylsp", {
  cmd = { "pylsp" },
  filetypes = { "python" },
  settings = {
    pylsp = {
      plugins = {
        -- Линт отдан nvim-lint + ruff, чтобы не было дублей диагностик
        pyflakes = { enabled = false },
        pycodestyle = { enabled = false },
        mccabe = { enabled = false },
        flake8 = { enabled = false },
        pylint = { enabled = false },
        ruff = { enabled = false },
        jedi_completion = { enabled = true },
        jedi_definition = { enabled = true },
        jedi_hover = { enabled = true },
        jedi_references = { enabled = true },
        jedi_signature_help = { enabled = true },
      },
    },
  },
})
vim.lsp.enable("pylsp")

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local buf = args.buf
    local bmap = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
    end
    bmap("n", "gd", vim.lsp.buf.definition, "LSP definition")
    bmap("n", "gi", vim.lsp.buf.implementation, "LSP implementation")
    bmap("n", "gr", vim.lsp.buf.references, "LSP references")
    bmap("n", "K", vim.lsp.buf.hover, "LSP hover")
    bmap("n", "<leader>rn", vim.lsp.buf.rename, "LSP rename")
    bmap("n", "<leader>ca", vim.lsp.buf.code_action, "LSP code action")
  end,
})
