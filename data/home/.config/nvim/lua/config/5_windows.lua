-- Window behavior: focus sizing, line wrapping and optional animations.
local map = vim.keymap.set
local animate = require("mini.animate")

-- Animations are off by default; <leader>aw turns them on.
if vim.g.minianimate_disable == nil then
  vim.g.minianimate_disable = true
end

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

local cache = {}
local busy = false
local focus_busy = false
local focus_scheduled = false
local focus_tabs = {}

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

-- Group editor windows into visual columns, left to right. Sidebars and
-- floating windows (terminal, pickers) are left alone.
local function editor_columns()
  local columns = {}
  local by_col = {}
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(w).relative == "" then
      local ft = vim.bo[vim.api.nvim_win_get_buf(w)].filetype
      if ft ~= "NvimTree" and not vim.wo[w].winfixwidth then
        local col = vim.api.nvim_win_get_position(w)[2]
        local width = vim.api.nvim_win_get_width(w)
        local group = by_col[col]
        if not group then
          group = { col = col, width = width, wins = {} }
          by_col[col] = group
          columns[#columns + 1] = group
        elseif group.width ~= width then
          return nil -- complex mixed layout; do not touch it
        end
        group.wins[#group.wins + 1] = w
      end
    end
  end
  table.sort(columns, function(a, b) return a.col < b.col end)
  return columns
end

local function set_column_width(column, width)
  for _, w in ipairs(column.wins) do
    if vim.api.nvim_win_is_valid(w) and vim.api.nvim_win_get_width(w) ~= width then
      pcall(vim.api.nvim_win_set_width, w, width)
    end
  end
end

local function apply_focus()
  if focus_busy or busy then return end
  if animate.is_active("resize") or animate.is_active("close") then return end

  local tab = vim.api.nvim_get_current_tabpage()
  local cols = editor_columns()
  if not cols then return end

  local active = vim.api.nvim_get_current_win()
  local active_idx
  for i, col in ipairs(cols) do
    for _, w in ipairs(col.wins) do
      if w == active then active_idx = i end
    end
  end
  if not active_idx then return end

  local count = #cols
  local sep = count - 1
  local area = sep
  for _, col in ipairs(cols) do area = area + col.width end

  if count >= 3 then
    local min_active = 24
    local narrow = math.floor((area - sep - min_active) / (count - 1))
    narrow = math.max(4, math.min(16, narrow))
    local active_width = area - sep - narrow * (count - 1)
    if active_width < narrow then return end

    focus_busy = true
    local resize_was_enabled = animate.config.resize.enable
    animate.config.resize.enable = false
    for i, col in ipairs(cols) do
      if i ~= active_idx then set_column_width(col, narrow) end
    end
    set_column_width(cols[active_idx], active_width)
    animate.config.resize.enable = resize_was_enabled
    focus_busy = false
    focus_tabs[tab] = true
    update_cache()
  elseif focus_tabs[tab] then
    -- Leaving a 3+ column layout: restore an even 2-column split.
    if count == 2 then
      local base = math.floor((area - sep) / 2)
      local active_width = area - sep - base
      focus_busy = true
      local resize_was_enabled = animate.config.resize.enable
      animate.config.resize.enable = false
      local other = active_idx == 1 and 2 or 1
      set_column_width(cols[other], base)
      set_column_width(cols[active_idx], active_width)
      animate.config.resize.enable = resize_was_enabled
      focus_busy = false
      update_cache()
    end
    focus_tabs[tab] = nil
  end
end

local function schedule_focus()
  if focus_scheduled then return end
  focus_scheduled = true
  vim.schedule(function()
    focus_scheduled = false
    apply_focus()
  end)
end

-- The active editor window shows full lines (wrapping); inactive windows keep
-- one screen row per source line, truncating the overflowing end.
local function update_wrap()
  local active = vim.api.nvim_get_current_win()
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(w).relative == "" then
      local ft = vim.bo[vim.api.nvim_win_get_buf(w)].filetype
      local editable = ft ~= "NvimTree"
      local wrap = editable and w == active
      if vim.wo[w].wrap ~= wrap then
        pcall(function() vim.wo[w].wrap = wrap end)
      end
    end
  end
end

-- Neovim resizes splits instantly. For a new split, put its size back to one
-- cell, restore the previous sizes of the other windows, then grow the new
-- window to its final size in steps.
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
      schedule_focus()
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
update_wrap()
schedule_focus()

local wrap_group = vim.api.nvim_create_augroup("WindowWrap", { clear = true })
vim.api.nvim_create_autocmd({ "WinEnter", "WinNew", "BufWinEnter", "TabEnter" }, {
  group = wrap_group,
  callback = update_wrap,
})
vim.api.nvim_create_autocmd("WinClosed", {
  group = wrap_group,
  callback = function() vim.schedule(update_wrap) end,
})

local group = vim.api.nvim_create_augroup("WindowLayout", { clear = true })

local function on_layout_event()
  if busy then return end
  if vim.g.minianimate_disable then update_cache() end
  schedule_focus()
end

vim.api.nvim_create_autocmd({ "WinEnter", "TabEnter", "VimResized", "WinNew" }, {
  group = group,
  callback = on_layout_event,
})

vim.api.nvim_create_autocmd("WinClosed", {
  group = group,
  callback = function()
    vim.schedule(function()
      if not busy then
        if vim.g.minianimate_disable then update_cache() end
        schedule_focus()
      end
    end)
  end,
})

vim.api.nvim_create_autocmd("WinNew", {
  group = group,
  callback = function()
    if busy then return end
    if vim.g.minianimate_disable then
      update_cache()
      return
    end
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
    if not busy then
      update_cache()
      schedule_focus()
    end
  end,
})

vim.api.nvim_create_autocmd("WinScrolled", {
  group = group,
  callback = function()
    if busy or animate.is_active("resize") or animate.is_active("close") then return end
    update_cache()
  end,
})
