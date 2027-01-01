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
│   │   ├── lib.sh
│   │   ├── setup.sh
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
│               └── cpp/          # clangd, clang-format, lightweight compiler check
└── windows/                      # Windows 10/11 platform
    ├── scripts/                  # user-level Windows configuration installer
    └── modules/
        ├── README.md
        ├── keyboard-manager/     # PowerToys Keyboard Manager profile and settings
        ├── vscode/               # selected VS Code settings for Vim and tmux
        └── windows-terminal/     # current Windows Terminal settings
```

Platform directories sit at the repository root, and each platform has its own
`scripts/` and `modules/` tree. The current installer and modules target
Ubuntu/WSL and use bash, apt, tmux and Unix paths. Future groups (for example
system packages or other configuration areas) can sit alongside `editor/`
under the relevant platform. Directory grouping is independent from logical
module ids: the installer finds each `module.yaml` by its `id`, so
`ubuntu/modules/editor/core-nvim` still has id `core-nvim`.

`ide/` is a group folder inside `ubuntu/modules/editor/`, not a module itself.
The shared part is `ubuntu/modules/editor/ide/core`; languages are sibling
modules under the same group. Windows modules live under `windows/modules/`;
`keyboard-manager/` stores the current PowerToys Keyboard Manager profile and
settings, `vscode/` stores the selected Vim and tmux settings and keybindings,
and `windows-terminal/` stores the current Windows Terminal settings. The
standalone Windows setup script installs these modules into the current user
profile; it does not yet share the Ubuntu module resolver or install editor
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

The installer resolves dependencies by depth-first traversal, so every
dependency appears before its dependents. The ordered module list is saved
to `${XDG_STATE_HOME:-$HOME/.local/state}/configs/modules`, and the Neovim
entry point reads that file to assemble plugins and load module settings
in the same order.

## Ubuntu setup

Run from the repository root. The default profile is `standard`.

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
| `standard` | `core-nvim`, `core-tmux`, `ui`, `search` |
| `python` | `standard` + `ide/python` (and `ide/core`) |
| `rust` | `standard` + `ide/rust` (and `ide/core`) |
| `cpp` | `standard` + `ide/cpp` (and `ide/core`) |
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

`setup.sh` uses `apt update` and `apt install -y` for missing packages. It then
copies the selected modules to:

- `~/.config/nvim/` (`init.lua` and `lua/modules/<module>/`)
- `~/.tmux.conf`
- `~/.tmux/keys.conf`
- `~/.tmux/plugins.conf`

Install hooks run for modules that declare one: TPM and tmux plugins, `pipx`
tools for Python, `rustup` for Rust, and a lightweight tool check for C++.
Finally `setup.sh` runs `nvim --headless "+Lazy! sync" +qa` to install plugins
with lazy.nvim.

`core-tmux` installs TPM into `~/.tmux/plugins/tpm` if it is missing and runs
plugin installation in an isolated tmux server so an existing session is not
interrupted.

## Windows setup

After extracting the repository ZIP, double-click `windows\scripts\setup.cmd`.
The launcher runs PowerShell and pauses so errors stay visible. From a terminal,
the same installer can be started with:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\setup.ps1
```

The script copies the Windows Terminal and PowerToys Keyboard Manager snapshots
and merges the selected VS Code settings and keybindings. Existing files are
backed up before changes. Exit PowerToys first. VS Code `extensions.json` is a
version record and is not installed automatically.

## Clean reset

```bash
./ubuntu/scripts/reset.sh
```

`reset.sh` removes Neovim config, plugins, data and cache, plus tmux config and
plugins, then reruns setup with the previously saved module list. Toolchains
and globally installed packages (Rust, Python tools, compilers) are preserved.
Options such as `--plan` are forwarded to `setup.sh`.

## Keymaps

Base (`core-nvim`):

- `jk`, `kj` in insert mode — back to normal mode
- `Space` — toggle fold
- `\nn`, `\nr`, `\na`, `\nq` — line number modes
- `\cl`, `\cc` — toggle cursor line/column
- `\Space` — toggle floating terminal
- In terminal mode: `\c` new, `\j` next, `\k` previous, `Esc` normal mode

UI (`ui`):

- `\aw` — toggle window animations (off by default)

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

- Python (`ide/python`): `pylsp` and `ruff` linting on enter/save/insert leave.
- Rust (`ide/rust`): `rust-analyzer` with clippy diagnostics, format on save
  through rust-analyzer/rustfmt, 100-column ruler for Rust buffers.
- C++ (`ide/cpp`): `clangd` with background indexing, `clang-format` available
  through the shared LSP format key. A compiler (`clang++` or `g++`) is assumed
  to be present; no build runner or extra plugin is added.

## Notes

- Set `CONFIGS_SKIP_APT=1`, `CONFIGS_SKIP_TOOLS=1` or `CONFIGS_SKIP_PLUGINS=1`
  to skip package installation, install/verify hooks or plugin sync during a
  dry test.
- `vim.g.mapleader` is `\`.
- `clipboard=unnamedplus` uses the system clipboard provider if available.
- Icons in the statusline, file tree and fuzzy finder need a Nerd Font in the
  terminal.
- tmux navigation uses `Ctrl-h/j/k/l` from `core-tmux`; `vim-tmux-navigator`
  from `core-nvim` provides the Neovim side.
