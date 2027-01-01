-- Window animations: animated window opening plus mini.animate for resize/close.
local map = vim.keymap.set
local animate = require("mini.animate")

animate.setup({
  cursor = { enable = false },
  scroll = { enable = false },
  resize = { enable = true },
  -- Opening splits is animated below; close uses mini.animate as is.
  open = { enable = false },
  close = { enable = true },
})

map("n", "<leader>aw", function()
  vim.g.minianimate_disable = not vim.g.minianimate_disable
  vim.notify("Window animations: " .. (vim.g.minianimate_disable and "off" or "on"))
end, { desc = "Toggle window animations" })

-- Neovim resizes splits instantly. For a new split, put its size back to one
-- cell, restore the previous sizes of the other windows, then grow the new
-- window to its final size in steps.
local cache = {}
local busy = false

local function snapshot()
  local res = {}
  for _, w in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_config(w).relative == "" then
      res[w] = {
        width = vim.api.nvim_win_get_width(w),
        height = vim.api.nvim_win_get_height(w),
      }
    end
  end
  return res
end

local function update_cache()
  cache = snapshot()
end

local function apply_state(state, orient)
  local setter = orient == "vertical" and vim.api.nvim_win_set_width
    or vim.api.nvim_win_set_height
  for id, size in pairs(state) do
    if vim.api.nvim_win_is_valid(id) then
      pcall(setter, id, orient == "vertical" and size.width or size.height)
    end
  end
end

local function animate_open(new_win)
  local cur = snapshot()
  local new_ids = {}
  for id in pairs(cur) do
    if not cache[id] then
      new_ids[#new_ids + 1] = id
    end
  end
  if #new_ids ~= 1 or new_ids[1] ~= new_win or next(cache) == nil then
    return
  end

  -- Find the orientation and the old window that was split.
  local max_dw, max_dh, parent_w, parent_h = 0, 0, nil, nil
  for id, old in pairs(cache) do
    local now = cur[id]
    if now then
      local dw, dh = old.width - now.width, old.height - now.height
      if dw > max_dw then max_dw, parent_w = dw, id end
      if dh > max_dh then max_dh, parent_h = dh, id end
    end
  end
  local orient
  if max_dw > 0 and max_dh == 0 then
    orient = "vertical"
  elseif max_dh > 0 and max_dw == 0 then
    orient = "horizontal"
  else
    return
  end
  local parent = orient == "vertical" and parent_w or parent_h
  if not parent then return end
  local prev = orient == "vertical" and cache[parent].width or cache[parent].height
  if prev < 3 then return end

  local final, start = {}, {}
  for id, size in pairs(cur) do
    final[id] = { width = size.width, height = size.height }
    start[id] = { width = size.width, height = size.height }
  end

  -- One cell goes to the new separator and one to the new window.
  if orient == "vertical" then
    for id, old in pairs(cache) do
      if start[id] then start[id].width = old.width end
    end
    start[parent].width = prev - 2
    start[new_win].width = 1
  else
    for id, old in pairs(cache) do
      if start[id] then start[id].height = old.height end
    end
    start[parent].height = prev - 2
    start[new_win].height = 1
  end

  local max_delta = 0
  for id, size in pairs(start) do
    local target = final[id]
    local delta = orient == "vertical"
      and math.abs(target.width - size.width)
      or math.abs(target.height - size.height)
    if delta > max_delta then max_delta = delta end
  end
  if max_delta == 0 then return end
  local n_steps = math.min(60, max_delta)

  busy = true
  local resize_was_enabled = animate.config.resize.enable
  animate.config.resize.enable = false
  apply_state(start, orient)

  vim.schedule(function()
    local function finish()
      apply_state(final, orient)
      animate.config.resize.enable = resize_was_enabled
      busy = false
      update_cache()
    end

    animate.animate(function(step)
      if step == 0 then return true end
      if not vim.api.nvim_win_is_valid(new_win) then finish(); return false end
      if step >= n_steps then finish(); return false end

      local t = step / n_steps
      local state = {}
      for id, size in pairs(start) do
        local target = final[id]
        state[id] = {
          width = math.floor(size.width + (target.width - size.width) * t + 0.5),
          height = math.floor(size.height + (target.height - size.height) * t + 0.5),
        }
      end
      apply_state(state, orient)
      return true
    end, function() return 250 / n_steps end, { max_steps = n_steps + 1 })
  end)
end

update_cache()

local group = vim.api.nvim_create_augroup("WindowAnimation", { clear = true })

vim.api.nvim_create_autocmd("WinNew", {
  group = group,
  callback = function()
    if busy then return end
    if vim.g.minianimate_disable then update_cache(); return end
    if animate.is_active("resize") or animate.is_active("close") then return end

    local cur = snapshot()
    local new_win
    for id in pairs(cur) do
      if not cache[id] then new_win = id end
    end
    if not new_win then return end
    animate_open(new_win)
  end,
})

vim.api.nvim_create_autocmd("User", {
  group = group,
  pattern = { "MiniAnimateDoneResize", "MiniAnimateDoneClose" },
  callback = function()
    if not busy then update_cache() end
  end,
})

vim.api.nvim_create_autocmd("WinScrolled", {
  group = group,
  callback = function()
    if busy or animate.is_active("resize") or animate.is_active("close") then return end
    update_cache()
  end,
})
