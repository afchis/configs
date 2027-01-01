-- Base Neovim options.
local opt = vim.opt

vim.g.mapleader = "\\" -- as before: leader is backslash

opt.number = true
opt.mouse = "a"
opt.termguicolors = true
opt.colorcolumn = "80"
opt.wrap = false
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
opt.clipboard = "unnamedplus" -- native Windows clipboard provider
opt.foldmethod = "indent"
opt.foldlevel = 99
opt.updatetime = 200

-- Faster key response in insert mode.
vim.api.nvim_create_autocmd("InsertEnter", { command = "setlocal timeoutlen=100" })
vim.api.nvim_create_autocmd("InsertLeave", { command = "setlocal timeoutlen=1000" })

-- Prefer an installed PowerShell for :! and :terminal; otherwise keep the
-- native Windows default (cmd.exe) untouched.
if vim.fn.has("win32") == 1 then
  local shell = nil
  if vim.fn.executable("pwsh") == 1 then
    shell = "pwsh"
  elseif vim.fn.executable("powershell") == 1 then
    shell = "powershell"
  end

  if shell then
    local init = "[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();"
      .. "$PSDefaultParameterValues['Out-File:Encoding']='utf8';"
    if shell == "pwsh" then
      init = init .. "$PSStyle.OutputRendering='plaintext';"
    end

    vim.o.shell = shell
    vim.o.shellcmdflag = "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command " .. init
    vim.o.shellredir = '2>&1 | %%{ "$_" } | Out-File %s; exit $LastExitCode'
    vim.o.shellpipe = '2>&1 | %%{ "$_" } | tee %s; exit $LastExitCode'
    vim.o.shellquote = ""
    vim.o.shellxquote = ""
  end
end
