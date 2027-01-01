-- Basic utilities (analogue of old/2_base_utils.vim).
local map = vim.keymap.set
local M = {}

-- -------------------------------------------------------------
-- -------------------=== Surround ===--------------------------
-- -------------------------------------------------------------
-- Was: vim-surround. Same commands: ys, cs, ds.
require("nvim-surround").setup()

-- -------------------------------------------------------------
-- -------------------=== Terminal ===--------------------------
-- -------------------------------------------------------------
-- Floating terminal over the editor (snacks.nvim terminal), same
-- keys as in old: <leader><Space> toggles, <leader>c opens a new
-- one, <leader>j / <leader>k switch between them.
local current = nil

local function terminal()
  return require("snacks").terminal
end

local function valid(t)
  return t and t.buf and t:buf_valid()
end

local function sorted_terminals()
  local terms = terminal().list()
  table.sort(terms, function(a, b)
    return a.buf < b.buf
  end)
  return terms
end

local function current_terminal()
  if valid(current) then
    return current
  end
  local terms = sorted_terminals()
  current = terms[#terms]
  return current
end

local function term_id(t)
  local info = t.buf and vim.b[t.buf].snacks_terminal
  return info and info.id or 0
end

local function open_terminal(count)
  current = terminal().open(nil, { win = { position = "float" }, count = count })
  -- snacks.nvim closes its terminals on ExitPre, and on Neovim 0.11 that
  -- aborts the first :qa! with "Type :qa and press <Enter> to exit Nvim".
  -- Drop that handler: Neovim's normal shutdown closes terminal jobs on
  -- quit, as it did for vim-floaterm.
  if current.augroup then
    pcall(vim.api.nvim_clear_autocmds, { group = current.augroup, event = "ExitPre" })
  end
  return current
end

function M.toggle()
  local t = current_terminal()
  if t then
    t:toggle()
  else
    open_terminal(1)
  end
end

function M.new()
  local max = 0
  for _, t in ipairs(sorted_terminals()) do
    max = math.max(max, term_id(t))
  end
  local cur = current_terminal()
  if valid(cur) then
    cur:hide()
  end
  open_terminal(max + 1)
end

function M.cycle(step)
  local terms = sorted_terminals()
  if #terms == 0 then
    M.toggle()
    return
  end
  local cur = current_terminal()
  local idx = 0
  for i, t in ipairs(terms) do
    if t == cur then
      idx = i
    end
  end
  local target
  if idx == 0 then
    target = step > 0 and terms[1] or terms[#terms]
  else
    target = terms[((idx - 1 + step) % #terms) + 1]
  end
  for _, t in ipairs(terms) do
    if t ~= target then
      t:hide()
    end
  end
  target:show():focus()
  current = target
  vim.cmd.startinsert()
end

function M.next()
  M.cycle(1)
end

function M.prev()
  M.cycle(-1)
end

-- snacks.nvim re-adds its ExitPre handler every time a terminal is shown.
-- Remove it again right before quitting so :qa! exits in one go.
vim.api.nvim_create_autocmd("QuitPre", {
  callback = function()
    for _, t in ipairs(sorted_terminals()) do
      if t.augroup then
        pcall(vim.api.nvim_clear_autocmds, { group = t.augroup, event = "ExitPre" })
      end
    end
  end,
})

map("n", "<leader><space>", [[<Cmd>lua require("config.2_base_utils").toggle()<CR>]])
map("t", "<leader><space>", [[<C-\><C-n><Cmd>lua require("config.2_base_utils").toggle()<CR>]])
map("t", "<leader>c", [[<C-\><C-n><Cmd>lua require("config.2_base_utils").new()<CR>]])
map("t", "<leader>j", [[<C-\><C-n><Cmd>lua require("config.2_base_utils").next()<CR>]])
map("t", "<leader>k", [[<C-\><C-n><Cmd>lua require("config.2_base_utils").prev()<CR>]])
map("t", "<Esc>", [[<C-\><C-n>]])

return M
