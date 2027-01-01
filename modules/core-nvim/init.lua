-- Neovim entry point: core options, plugins and enabled modules.

require("modules.core-nvim.options")
require("modules.core-nvim.keys")

local state_home = os.getenv("XDG_STATE_HOME")
if not state_home or state_home == "" then
  state_home = vim.fn.expand("~/.local/state")
end
local state_path = state_home .. "/configs/modules"

local enabled = { "core-nvim" }
local ok, lines = pcall(vim.fn.readfile, state_path)
if ok then
  local list = {}
  for _, line in ipairs(lines) do
    line = line:gsub("%s+$", "")
    if line ~= "" and not line:match("^#") then
      list[#list + 1] = line
    end
  end
  if #list > 0 then
    enabled = list
  end
end

-- lazy.nvim: plugin manager, bootstraps itself on first launch.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

local function module_path(id, suffix)
  return "modules." .. id:gsub("/", ".") .. "." .. suffix
end

local function load_optional(path)
  local ok_require, mod = pcall(require, path)
  if ok_require then
    return mod
  end
  local msg = tostring(mod)
  if msg:find("module '" .. path .. "' not found", 1, true) then
    return nil
  end
  error(msg)
end

local specs = {}
for _, id in ipairs(enabled) do
  local plugins = load_optional(module_path(id, "plugins"))
  if type(plugins) == "table" then
    vim.list_extend(specs, plugins)
  end
end

require("lazy").setup(specs, {
  checker = { enabled = false }, -- no background update checks
})

-- Load module settings after plugin setup, in dependency order.
for _, id in ipairs(enabled) do
  for _, part in ipairs({ "config", "lsp", "keys" }) do
    load_optional(module_path(id, part))
  end
end
