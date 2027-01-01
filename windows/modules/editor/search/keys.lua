-- Search and file tree keymaps.
local map = vim.keymap.set

local function fzf_command(command, required)
  return function()
    for _, name in ipairs(required) do
      if vim.fn.executable(name) ~= 1 then
        vim.notify(("FzfLua %s requires '%s' on PATH"):format(command, name), vim.log.levels.WARN)
        return
      end
    end
    vim.cmd("FzfLua " .. command)
  end
end

-- File tree.
map("n", "<C-t>", "<Cmd>NvimTreeToggle<CR>", { desc = "Toggle file tree" })

-- Fuzzy finder. Each action checks the external tools it needs.
map("n", "<C-f>", fzf_command("files", { "fzf" }), { desc = "Find files" })
map("n", "<leader>ff", fzf_command("files", { "fzf" }), { desc = "Find files" })
map("n", "<leader>fg", fzf_command("live_grep", { "fzf", "rg" }), { desc = "Live grep" })
map("n", "<leader>fb", fzf_command("buffers", { "fzf" }), { desc = "Find buffers" })
map("n", "<leader>fc", fzf_command("git_commits", { "fzf", "git" }), { desc = "Find git commits" })
