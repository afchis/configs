# Windows editor modules

Native Windows configuration for Neovim and Neovide. The stack is independent
of the Ubuntu modules, WSL and tmux. It currently contains no LSP, formatter
or DAP support.

## Modules and load order

The installer discovers modules under `windows/modules/editor/` from
`module.yaml`, resolves `requires` and writes the enabled order to
`%LOCALAPPDATA%\nvim-data\configs\modules`.

| Module | Role | Requires |
| --- | --- | --- |
| `core-nvim` | Base options, keymaps, lazy.nvim entry, floating terminal, surround | - |
| `ui` | gruvbox colorscheme, lualine, devicons, window behavior and animations | `core-nvim` |
| `search` | nvim-tree file tree and fzf-lua fuzzy finder | `core-nvim`, `ui` |

Resolved order: `core-nvim`, `ui`, `search`.

`lazy.nvim` is bootstrapped by `core-nvim/init.lua` into
`%LOCALAPPDATA%\nvim-data\lazy\lazy.nvim`. The entry loads plugin specs and
module settings in the saved order. If `lazy.nvim` cannot be bootstrapped (for
example, Git is unavailable), base options and keymaps still load and the error
is reported with `vim.notify`.

## Plugins

`lazy.nvim` manages these plugins:

- `core-nvim`: `nvim-surround`, `snacks.nvim` (floating terminal)
- `ui`: `gruvbox.nvim`, `nvim-web-devicons`, `lualine.nvim`, `mini.animate`
- `search`: `fzf-lua`, `nvim-tree.lua`

Animations are disabled by default; `<leader>wa` toggles them.

## Windows adaptations

- Config, data/state and lazy paths follow Neovim's Windows `stdpath`
  (`%LOCALAPPDATA%\nvim` and `%LOCALAPPDATA%\nvim-data`).
- `:!` and `:terminal` use `pwsh` when available, then Windows PowerShell,
  then the native default. The floating terminal uses the same shell.
- `clipboard=unnamedplus` uses the native Windows clipboard provider.
- `nvim-tree` filesystem watchers are disabled because libuv watchers are
  unreliable on native Windows. Refresh the tree explicitly or on focus.
- Fuzzy finder keymaps check for `fzf`, `rg` and `git` before running and show
  a warning when a required tool is missing instead of raising an error.
- Window focus is native: `Ctrl-h/j/k/l` and `Ctrl-arrows` move focus in the
  matching direction in normal and terminal modes.
- Base options, keymaps, colorscheme, statusline, window layout behavior and
  floating terminal behavior match the Ubuntu `core-nvim`, `ui` and `search`
  modules. There is no `core-tmux`, `vim-tmux-navigator`, `ide/core` or
  language module on Windows.

## Requirements

- Neovim or Neovide. Neovide uses the same Neovim configuration.
- Git on `PATH` for the first `lazy.nvim` bootstrap and plugin installation.
- `fzf` on `PATH` for fuzzy finder actions.
- `rg` on `PATH` for live grep; `git` is also needed for git commits.
- A Nerd Font for statusline, tree and finder icons.

## Installation and backups

Run `windows\scripts\setup.cmd` (or `windows\scripts\setup.ps1` from a
terminal). The installer copies `*.lua` from each module to
`%LOCALAPPDATA%\nvim\lua\modules\<id>\` and `core-nvim/init.lua` to
`%LOCALAPPDATA%\nvim\lua\configs\entry.lua`. It preserves existing
`%LOCALAPPDATA%\nvim\init.lua` code by adding or updating a managed loader
block:

```lua
-- >>> afchis/configs windows editor >>>
require("configs.entry")
-- <<< afchis/configs windows editor <<<
```

Existing target files are backed up under
`%LOCALAPPDATA%\configs\backups\windows\` before modification. Unrelated files
in the Neovim config directory are left untouched. Installation stops before
changes if `init.vim` exists or managed markers are malformed. When the module
list changes, obsolete module directories recorded in the previous state file
are backed up and removed.

After installation, start Neovim or Neovide to let `lazy.nvim` install the
plugins.
