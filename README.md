# Configs

Modular tmux and Neovim configuration, installed from one repository.
A minimal machine gets the core editor and multiplexer; interface, search,
shared IDE infrastructure and language support are added independently.

Primary development targets Linux (Ubuntu). Windows support follows behind:
compatible changes are adapted gradually in separate native Windows modules,
so features may lag behind or differ between platforms.

## Structure

```
configs/
├── README.md
├── ubuntu/                       # Ubuntu / WSL platform
│   ├── scripts/
│   │   ├── install/              # individual setup steps called by setup.sh
│   │   ├── lib.sh
│   │   ├── setup.sh
│   │   ├── update-nvim.sh
│   │   └── reset.sh
│   └── modules/
│       └── editor/               # editor and terminal stack
│           ├── core-nvim/        # base Neovim options, keys, floating terminal, surround
│           ├── core-tmux/        # tmux settings, keys, plugins, TPM installer
│           ├── ui/               # colorscheme, statusline, icons, window behavior
│           ├── search/           # file tree and fuzzy finder
│           └── ide/
│               ├── core/         # shared completion, linting, diagnostics, LSP keys
│               ├── python/       # pylsp, ruff, pipx install hook
│               ├── rust/         # rust-analyzer, clippy, rustfmt, rustup install hook
│               └── cpp/          # C++ compiler, clangd, clang-format, cmake, gdb
└── windows/                      # Windows 10/11 platform
    ├── scripts/                  # user-level Windows configuration installer and fast Neovim update
    └── modules/
        ├── README.md
        ├── editor/               # native Neovim/Neovide modules
        │   ├── core-nvim/        # base options, keys, floating terminal, surround
        │   ├── ui/               # colorscheme, statusline, icons, window behavior
        │   └── search/           # file tree and fuzzy finder
        ├── keyboard-manager/     # PowerToys Keyboard Manager profile and settings
        ├── vscode/               # selected VS Code settings for Vim and tmux
        └── windows-terminal/     # current Windows Terminal settings
```

Platform directories sit at the repository root, and each platform has its own
`scripts/` and `modules/` tree. The Ubuntu installer and modules target
Ubuntu/WSL and use bash, apt, tmux and Unix paths; the Windows installer uses
native PowerShell paths and commands. Future groups (for example system
packages or other configuration areas) can sit alongside `editor/` under the
relevant platform. Directory grouping is independent from logical module ids:
the installer finds each `module.yaml` by its `id`, so
`ubuntu/modules/editor/core-nvim` still has id `core-nvim`.

`ide/` is a group folder inside `ubuntu/modules/editor/`, not a module itself.
The shared part is `ubuntu/modules/editor/ide/core`; languages are sibling
modules under the same group. Windows modules live under `windows/modules/`.
`windows/modules/editor/` is a group holding the native Windows Neovim/Neovide
modules with the same logical ids for the supported subset (`core-nvim`, `ui`,
`search`); it has no tmux, LSP, formatter or DAP modules yet and does not depend
on Ubuntu or WSL. `keyboard-manager/` stores the current PowerToys Keyboard
Manager profile and settings, `vscode/` stores the selected Vim and tmux
settings and keybindings, and `windows-terminal/` stores the current Windows
Terminal settings. The standalone Windows setup script resolves and installs
these modules into the current user profile; it does not install external
toolchains.

Each Ubuntu module directory contains its own files:

- `module.yaml` — manifest: `id`, `requires`, `apt`, `detect_any`, `install`, `verify`.
- `*.lua` — Neovim plugin specs, settings, LSP config and keys.
- `install.sh` — optional tool install hook (for example `rustup` or `pipx`).
- `tmux.conf`, `keys.conf`, `plugins.conf` — tmux module files.

## Dependencies and loading

```
core-nvim ──┬── ui
            ├── search
            └── ide/core ──┬── ide/python
                           ├── ide/rust
                           └── ide/cpp

core-tmux  (independent)
```

- `core-nvim` and `core-tmux` are always installed.
- `ui` and `search` only require `core-nvim`.
- Each language module requires `ide/core`.
- `ide/core` requires `core-nvim`.
- Language modules never require each other.

The native Windows editor modules use the same logical ids and a compatible
order for the supported subset: `ui` requires `core-nvim`, and `search`
requires `core-nvim` and `ui`. The resolved order is `core-nvim`, `ui`,
`search`. There are no Windows `core-tmux` or `ide/*` modules yet.

The installer resolves dependencies by depth-first traversal, so every
dependency appears before its dependents. The ordered module list is saved
to `${XDG_STATE_HOME:-$HOME/.local/state}/configs/modules`, and the Neovim
entry point reads that file to assemble plugins and load module settings
in the same order.

The Windows installer uses the same depth-first rule for its editor modules
and saves their order to `%LOCALAPPDATA%\nvim-data\configs\modules`.

## Ubuntu setup

Run from the repository root. The default profile is `standard`, which includes
Python, Rust and C++ development tools.

```bash
./ubuntu/scripts/setup.sh --plan
./ubuntu/scripts/setup.sh --profile minimal
./ubuntu/scripts/setup.sh --profile standard
./ubuntu/scripts/setup.sh --profile python
./ubuntu/scripts/setup.sh --profile rust
./ubuntu/scripts/setup.sh --profile cpp
./ubuntu/scripts/setup.sh --profile all
```

Profiles:

| Profile | Modules |
| --- | --- |
| `minimal` | `core-nvim`, `core-tmux` |
| `standard` | `core-nvim`, `core-tmux`, `ui`, `search`, `ide/python`, `ide/rust`, `ide/cpp` |
| `python` | `core-nvim`, `core-tmux`, `ui`, `search`, `ide/python` |
| `rust` | `core-nvim`, `core-tmux`, `ui`, `search`, `ide/rust` |
| `cpp` | `core-nvim`, `core-tmux`, `ui`, `search`, `ide/cpp` |
| `all` | `core-nvim`, `core-tmux`, `ui`, `search`, all three languages |

Explicit module roots can be passed instead of a profile:

```bash
./ubuntu/scripts/setup.sh --modules ui,ide/python
./ubuntu/scripts/setup.sh --profile standard --auto
```

`--auto` adds language modules when their runtime is already on `PATH`
(`python3` for Python, `cargo` or `rustup` for Rust, `clang++` or `g++` for C++).
`--plan` prints the resolved load order, apt packages, install hooks and state
path without changing anything.

`setup.sh` calls the individual setup scripts below; apt installation uses
`apt update` and `apt install -y` for missing packages. It copies the selected
modules to:

- `~/.config/nvim/` (`init.lua` and `lua/modules/<module>/`)
- `~/.tmux.conf`
- `~/.tmux/keys.conf`
- `~/.tmux/plugins.conf`

Install hooks run for modules that declare one: TPM and tmux plugins, `pipx`
tools for Python, `rustup` for Rust, and a toolchain check for C++.
Finally `setup.sh` runs `nvim --headless "+Lazy! sync" +qa` to install plugins
with lazy.nvim.

`core-tmux` installs TPM into `~/.tmux/plugins/tpm` if it is missing and runs
plugin installation in an isolated tmux server so an existing session is not
interrupted.

### Individual setup scripts

`setup.sh` calls these scripts under `ubuntu/scripts/install/`; each can also be
run separately from the repository root. They accept `--plan` and `--help`.

```bash
./ubuntu/scripts/install/apt-base.sh --plan
./ubuntu/scripts/install/apt-base.sh
./ubuntu/scripts/install/neovim.sh
./ubuntu/scripts/install/tmux.sh
./ubuntu/scripts/install/cpp.sh
./ubuntu/scripts/install/rust.sh
./ubuntu/scripts/install/python.sh
```

- `apt-base.sh` installs apt packages for `core-nvim`, `core-tmux`, `ui` and `search`; `--modules` selects other module roots.
- `neovim.sh` installs Neovim packages, replaces `~/.config/nvim` with a backup, updates module state and syncs plugins. Without `--modules` it reuses saved Neovim modules. Use `--modules core-nvim,ui,search,ide/rust` (or another language module) to include its Neovim LSP configuration.
- `tmux.sh` installs tmux and copies its configuration without touching Neovim files.
- `cpp.sh`, `rust.sh` and `python.sh` install and verify their toolchains only; run `neovim.sh` with the matching module for Neovim LSP configuration.

## Windows setup

After extracting the repository ZIP, double-click `windows\scripts\setup.cmd`.
The launcher runs PowerShell and pauses so errors stay visible. From a terminal,
the same installer can be started with:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\setup.ps1
```

The script installs the available Windows modules:

- Windows Terminal and PowerToys Keyboard Manager snapshots are restored.
- VS Code settings are merged by top-level setting name and keybindings by
  exact entry, preserving unrelated user entries.
- Native Neovim/Neovide editor modules are installed under
  `%LOCALAPPDATA%\nvim`: module Lua files in `lua\modules\<id>`,
  `core-nvim/init.lua` as `lua\configs\entry.lua`, and module order in
  `%LOCALAPPDATA%\nvim-data\configs\modules`.

Existing target files are backed up before changes under
`%LOCALAPPDATA%\configs\backups\windows\`. The Neovim installer preserves
existing `init.lua` code by adding or updating a marked loader block; other
files in the Neovim config directory are left in place. It stops before
changing targets if `init.vim` exists or the managed markers are malformed.
Exit PowerToys first. VS Code `extensions.json` is a version record and is not
installed automatically.

Neovide uses the same Neovim configuration, so no separate editor config is
needed. On first launch, lazy.nvim bootstraps itself and clones plugins, which
requires Git on `PATH`. The fuzzy finder actions require `fzf`; live grep and
git commits also use `rg` and `git`. Search actions show a warning instead of
failing when a required tool is missing. Icons need a Nerd Font. The Windows
editor stack does not use Ubuntu, WSL or tmux and currently has no LSP,
formatters or DAP.

## Fast Neovim config update

After `git pull`, these scripts replace only the installed Neovim configuration
from the current repository checkout. They do not run the full setup wizard,
install apt packages, change tmux, Windows Terminal, PowerToys or VS Code, run
install hooks or sync plugins.

### Ubuntu

Run from the repository root:

```bash
./ubuntu/scripts/update-nvim.sh
```

The script reuses the saved Neovim modules from
`${XDG_STATE_HOME:-$HOME/.local/state}/configs/modules`, dropping non-Neovim
modules such as `core-tmux` from the copied files. If no saved Neovim modules
are found, it installs `core-nvim`, `ui` and `search`. To change the selection
at the same time:

```bash
./ubuntu/scripts/update-nvim.sh --modules core-nvim,ui,search,ide/python
```

Dependencies are added automatically. The previous `~/.config/nvim` is moved to
`${XDG_STATE_HOME:-$HOME/.local/state}/configs/backups/ubuntu/nvim-<timestamp>/nvim`
(with the previous module state saved as `modules-state` when it is rewritten)
before the new configuration is installed. Restart Neovim afterwards; plugins
keep their existing data and are not synced by this script.

### Windows

Double-click `windows\scripts\update-nvim.cmd`, or from the repository root
run:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\update-nvim.ps1
```

The script replaces the editor modules under `%LOCALAPPDATA%\nvim` with all
current `windows/modules/editor` modules (`core-nvim`, `ui`, `search`), updates
`lua\configs\entry.lua` and the managed `init.lua` loader block, and updates
`%LOCALAPPDATA%\nvim-data\configs\modules`. Existing `init.lua` code outside
the managed block and unrelated files in `%LOCALAPPDATA%\nvim` are preserved.
It stops without changes if `init.vim` exists or the managed markers are
malformed. The old configuration and module state are copied to
`%LOCALAPPDATA%\configs\backups\windows\<timestamp>\` first. Restart Neovim
and Neovide afterwards; plugins are not synced by this script.

## Clean reset

```bash
./ubuntu/scripts/reset.sh
```

`reset.sh` removes Neovim config, plugins, data and cache, plus tmux config and
plugins, then reruns setup with the previously saved module list. Toolchains
and globally installed packages (Rust, Python tools, compilers) are preserved.
Options such as `--plan` are forwarded to `setup.sh`.

## Keymaps

The Windows editor modules use the same base, UI and search keymaps below;
the IDE keymaps apply to the Ubuntu modules only for now.

Base (`core-nvim`):

- `jk`, `kj` in insert mode — back to normal mode
- `Space` — toggle fold
- `\nn`, `\nr`, `\na`, `\nq` — line number modes
- `\cl`, `\cc` — toggle cursor line/column
- On Windows only: `Ctrl-h/j/k/l`, `Ctrl-arrows` — focus window left/down/up/right
- `\Space` — toggle floating terminal
- In terminal mode: `\c` new, `\j` next, `\k` previous, `Esc` normal mode

UI (`ui`):

- `\wa` — toggle window animations (off by default)

Search (`search`):

- `Ctrl-t` — toggle file tree
- `Ctrl-f`, `\ff` — find files
- `\fg` — live grep
- `\fb` — buffers
- `\fc` — git commits

IDE shared (`ide/core`):

- `gd` — definition
- Built-in Neovim LSP keys: `K`, `grn`, `gra`, `grr`, `gri`, `grt`, `gO`, `[d`/`]d`
- `\f` — format buffer with an attached LSP client

Language specifics:

- Python (`ide/python`): `python3`, `python3-venv`, `python3-dev`, `python3-pip`
  and `python-is-python3`, plus native build helpers (`build-essential`,
  `pkg-config`, `libffi-dev`, `libssl-dev`) and `pipx` for `pylsp` and `ruff`
  linting on enter/save/insert leave.
- Rust (`ide/rust`): installed through `rustup` (not `apt`) with
  `rust-analyzer`, clippy, rustfmt and rust-src. `rust-analyzer` provides
  clippy diagnostics, format on save through rust-analyzer/rustfmt, and a
  100-column ruler for Rust buffers.
- C++ (`ide/cpp`): `clangd` with background indexing, `clang-format` available
  through the shared LSP format key. The module installs a C++ compiler and
  build tools (`build-essential`, `cmake`, `gdb`, `pkg-config`) along with
  `clangd` and `clang-format`; no Neovim build runner or extra plugin is added.

## Notes

- Set `CONFIGS_SKIP_APT=1`, `CONFIGS_SKIP_TOOLS=1` or `CONFIGS_SKIP_PLUGINS=1`
  to skip package installation, install/verify hooks or plugin sync during a
  dry test.
- `vim.g.mapleader` is `\`.
- `clipboard=unnamedplus` uses the system clipboard provider if available.
- On Windows, `:!` and `:terminal` use `pwsh` when installed, then Windows
  PowerShell, then the native default; the floating terminal uses the same
  shell.
- Icons in the statusline, file tree and fuzzy finder need a Nerd Font in the
  terminal.
- tmux navigation uses `Ctrl-h/j/k/l` from `core-tmux`; `vim-tmux-navigator`
  from Ubuntu `core-nvim` provides the Neovim side. Windows provides native
  `Ctrl-h/j/k/l` and `Ctrl-arrow` window focus without tmux.
