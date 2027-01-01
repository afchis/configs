# Windows scripts

## Setup

After extracting the repository ZIP, double-click `windows\scripts\setup.cmd`.
The launcher runs PowerShell and pauses so errors stay visible. From a terminal,
the same installer can be started from the repository root with:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\setup.ps1
```

The script installs the available Windows configuration modules for the current
user:

- Windows Terminal `settings.json` is restored from the module snapshot.
- PowerToys Keyboard Manager `default.json` and `settings.json` are restored
  from the module snapshots. Exit PowerToys before running the script.
- VS Code `settings.json` is merged by top-level setting name: module entries
  replace matching entries and all unrelated settings remain.
- VS Code `keybindings.json` is merged by exact entry: existing bindings stay in
  place and missing module bindings are appended once.
- Native Neovim/Neovide modules from `windows/modules/editor/` are installed
  under `%LOCALAPPDATA%\nvim`: module Lua files go to `lua\modules\<id>\`,
  `core-nvim/init.lua` goes to `lua\configs\entry.lua`, and the resolved module
  order goes to `%LOCALAPPDATA%\nvim-data\configs\modules`. Neovide uses the
  same Neovim configuration.

For Neovim, an existing `%LOCALAPPDATA%\nvim\init.lua` is preserved: the
installer adds or updates a marked loader block that calls
`require("configs.entry")` and keeps the rest of the file. It stops before
changing targets if `init.vim` exists or the managed markers are malformed.
Other files in the Neovim config directory are left untouched. When the module
list changes, module directories recorded in the previous state file that are
no longer selected are backed up and removed.

Existing target files are copied to a timestamped backup directory under
`%LOCALAPPDATA%\configs\backups\windows\` before modification. Use `-BackupRoot`
to choose another backup directory. VS Code files are JSONC; comments and
formatting are normalized only when a file actually has to be rewritten, and
the original remains in the backup.

After installation, start Neovim or Neovide. On first launch lazy.nvim
bootstraps itself and installs plugins, which requires Git on `PATH`. Search
actions need `fzf`, `rg` and `git` as appropriate; the installer reports
missing tools, and the keymaps warn instead of failing. Icons need a Nerd
Font. The Windows editor stack does not depend on Ubuntu, WSL or tmux and
currently has no LSP, formatters or DAP.

`windows/modules/vscode/extensions.json` records extension versions and is not
installed by this script.

Optional parameters `-LocalAppData` and `-AppData` override the standard profile
paths for testing. `-SkipProcessCheck` skips the PowerToys running check for
tests.

## Fast Neovim update

After `git pull`, double-click `windows\scripts\update-nvim.cmd`, or from the
repository root run:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\update-nvim.ps1
```

This updates only the Windows Neovim/Neovide editor configuration. It copies all
current `windows/modules/editor` modules (`core-nvim`, `ui`, `search`), replaces
`lua\modules` and `lua\configs\entry.lua`, updates the managed loader block in
`init.lua` while preserving code outside it, updates
`%LOCALAPPDATA%\nvim-data\configs\modules`, and leaves unrelated files in
`%LOCALAPPDATA%\nvim` in place. The previous configuration and module state are
copied to `%LOCALAPPDATA%\configs\backups\windows\<timestamp>\` before
changes. It stops before changing anything if `init.vim` exists or the managed
markers are malformed.

It does not install packages, sync plugins or change Windows Terminal,
PowerToys or VS Code settings. Restart Neovim and Neovide after it completes.
`-LocalAppData` overrides `%LOCALAPPDATA%` for isolated testing.
