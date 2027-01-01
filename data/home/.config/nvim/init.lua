-- Neovim: minimal configuration, an analogue of the old ~/.vimrc.
-- Same order as old: general -> plugins -> visual -> utils -> navigation -> ide -> windows.

require("config.0_general")

-- lazy.nvim: plugin manager, bootstraps itself on first launch.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins", {
  checker = { enabled = false }, -- no background update checks
})

require("config.1_visual")
require("config.2_base_utils")
require("config.3_navigation")
require("config.4_ide")
require("config.5_windows")
