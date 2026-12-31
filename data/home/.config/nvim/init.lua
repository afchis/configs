-- Neovim: минимальная конфигурация, аналог старого ~/.vimrc.
-- Порядок как в old: general -> плагины -> visual -> utils -> navigation -> ide.

require("config.0_general")

-- lazy.nvim: менеджер плагинов, скачается сам при первом запуске.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins", {
  checker = { enabled = false }, -- без фоновых проверок обновлений
})

require("config.1_visual")
require("config.2_base_utils")
require("config.3_navigation")
require("config.4_ide")
