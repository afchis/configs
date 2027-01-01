# Neovim: minimal configuration

An analogue of the old `~/.vimrc` from the `old` branch, rewritten for Neovim.
Requires Neovim 0.11+ (Ubuntu 26.04 ships 0.11.6 via apt).

## Layout (same as in old)

```
~/.config/nvim/
├── init.lua                  -- short entry point: loads everything in order
├── lua/
│   ├── plugins.lua           -- plugin list (was: the Plug block in .vimrc)
│   └── config/
│       ├── 0_general.lua     -- options and hotkeys
│       ├── 1_visual.lua      -- colorscheme and statusline
│       ├── 2_base_utils.lua  -- surround, floating terminal
│       ├── 3_navigation.lua  -- nvim-tree, fzf, tmux navigator
│       ├── 4_ide.lua         -- LSP, completion, linter, diagnostics
│       └── 5_windows.lua     -- focus sizing and window animations
└── README.md
```

The repository also carries tmux: `data/home/.tmux.conf` and TPM in
`data/home/.tmux/plugins/tpm`, copied to `~/.tmux.conf` and `~/.tmux/`.
tmux plugins are installed by TPM (the setup script does it automatically;
manually: `prefix + I` inside tmux).

`init.lua` loads files in the same order as the old `.vimrc`:
`0_general` → plugins → `1_visual` → `2_base_utils` → `3_navigation` → `4_ide` → `5_windows`.

## Install

On a fresh environment (Ubuntu / WSL), run once:

```bash
./scripts/setup.sh
```

The script checks the base apt packages (`tmux`, `neovim`, `fzf`, `ripgrep`, `git`),
installs the missing ones, copies `data/home/` to `~` (Neovim and tmux configs
with TPM), and installs plugins: tmux via TPM, Neovim via `lazy.nvim`.

Additionally for Python work (not handled by the script):

```bash
pip install python-lsp-server ruff
```

Icons need a Nerd Font. For `clipboard=unnamedplus` in WSL, install
`win32yank` (or `wl-clipboard` in WSLg).

### Clean re-apply

To apply the repository completely from scratch (after a broken environment,
or when local files must match the repository exactly):

```bash
./scripts/reset.sh
```

It removes `~/.config/nvim`, `~/.local/share/nvim`, `~/.local/state/nvim`,
`~/.cache/nvim`, `~/.tmux.conf` and `~/.tmux` (already installed tmux plugins
and resurrect sessions included), then runs `scripts/setup.sh`. Restart tmux
and Neovim afterwards.

## Keys

| Keys | Action |
|--|--|
| `<C-t>` | toggle the file tree (nvim-tree) |
| `<C-f>` | reveal the current file in the tree |
| `\ff` / `\fg` / `\fb` / `\fc` | files / grep / buffers / commits (fzf-lua) |
| `\<Space>` | toggle the floating terminal (`<Esc>` leaves terminal mode) |
| `\c` / `\j` / `\k` (inside the terminal) | new floating terminal / next / previous |
| `\aw` | toggle window animations (off by default; resize/open/close) |
| `gd` / `K` | definition / hover (LSP) |
| `grn` / `gra` / `grr` / `gri` | rename / code action / references / implementation (LSP) |
| `grt` / `gO` | type definition / document symbols (LSP) |
| `[d` / `]d` / `<C-w>d` | previous / next diagnostic / diagnostic float |
| `<Space>` | toggle fold; `jk` / `kj` in insert mode return to normal |

Inside the tree the plugin's own keys work: `Enter` opens a file or expands a
directory, `a` adds, `d` deletes, `r` renames, `?` shows help.

## How it maps to the old setup

| Was in Vim | Now in Neovim | Plugin |
|--|--|--|
| vim-airline + themes | lualine.nvim | yes |
| vim-devicons | nvim-web-devicons | yes |
| dracula / gruvbox / ... | gruvbox.nvim (working choice, theme not final) | yes |
| vim-lsp + asyncomplete + vim-lsp-settings + asyncomplete-lsp | built-in LSP (pylsp) + blink.cmp | partly |
| ale | nvim-lint + ruff | yes |
| vim-surround | nvim-surround | yes |
| fzf + fzf.vim | fzf-lua | yes |
| vim-commentary | built-in `gc` / `gcc` | no |
| vim-floaterm | snacks.nvim terminal | yes |
| nerdtree | nvim-tree.lua | yes |
| vim-polyglot | built-in Neovim filetype plugins | no |
| vim-tmux-navigator | vim-tmux-navigator (Ctrl-hjkl between Neovim windows and tmux panes) | yes |
| indentLine | replaced with nothing | no |

## Differences

- No format-on-save (the old ALE did fix on save).
  If needed: `:!ruff format %`.
- LSP is configured for Python only (pylsp); add other languages one by one.
- Tokyo Night was broken in Vim (it is a Neovim plugin); here it can be added
  as a regular plugin if desired.
- With 3 or more vertical editor windows, the active window expands and the
  other columns narrow to 16 cells (less in very small layouts). Going back to
  two columns restores an even split.
- The active editor window wraps long lines; inactive windows do not wrap,
  so each source line stays on one screen row and the overflow is hidden.
- Window animations run inside terminal Neovim (`mini.animate`, in cell steps).
  For pixel-smooth window movement, a GUI such as Neovide is required.
