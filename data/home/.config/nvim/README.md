# Neovim: минимальная конфигурация

Аналог старого `~/.vimrc` из ветки `old`, переписанный под Neovim.
Требуется Neovim 0.11+ (в Ubuntu 26.04 из apt ставится 0.11.6).

## Структура (как в old)

```
~/.config/nvim/
├── init.lua                  -- короткий вход: собирает всё по порядку
├── lua/
│   ├── plugins.lua           -- список плагинов (было: блок Plug в .vimrc)
│   └── config/
│       ├── 0_general.lua     -- опции и горячие клавиши
│       ├── 1_visual.lua      -- тема и статусная строка
│       ├── 2_base_utils.lua  -- surround, терминал
│       ├── 3_navigation.lua  -- дерево файлов, fzf
│       └── 4_ide.lua         -- LSP, дополнение, линтер, диагностики
└── README.md
```

`init.lua` подключает файлы в том же порядке, что старый `.vimrc`:
`0_general` → плагины → `1_visual` → `2_base_utils` → `3_navigation` → `4_ide`.

## Как поставить

Скопировать конфиг из репозитория (скрипт ничего не устанавливает):

```bash
./scripts/setup/neovim.sh   # копирует data/home/. в ~/
```

Или вручную:

```bash
cp -r data/home/. ~/
```

Зависимости ставятся отдельно и один раз:

```bash
sudo apt install neovim fzf ripgrep
pip install python-lsp-server ruff
```

Плагины `lazy.nvim` скачивает сам с GitHub при первом запуске `nvim`
(вручную: `nvim --headless "+Lazy! sync" +qa` или `:Lazy sync` внутри Neovim).
Для иконок нужен Nerd Font. Для `clipboard=unnamedplus` в WSL —
`win32yank` (или `wl-clipboard` в WSLg).

## Что соответствует старому конфигу

| Было в Vim | Стало в Neovim | Плагин |
|--|--|--|
| vim-airline + темы | lualine.nvim | да |
| vim-devicons | nvim-web-devicons | да |
| dracula / gruvbox / ... | gruvbox.nvim (рабочий вариант, тема не закреплена) | да |
| vim-lsp + asyncomplete + vim-lsp-settings + asyncomplete-lsp | встроенный LSP (pylsp) + blink.cmp | частично |
| ale | nvim-lint + ruff | да |
| vim-surround | nvim-surround | да |
| fzf + fzf.vim | fzf-lua | да |
| vim-commentary | встроенное `gc` / `gcc` | нет |
| vim-floaterm | встроенный `:terminal` | нет |
| nerdtree | встроенный netrw (`:Ex`, `:Lexplore`) | нет |
| vim-polyglot | встроенные filetype-плагины Neovim | нет |
| vim-tmux-navigator | Ctrl-hjkl работает в окнах Neovim; для tmux — настройка tmux | нет |
| indentLine | не заменено | нет |

## Отличия

- Автоформатирования при сохранении нет (старый ALE делал fix on save).
  При необходимости: `:!ruff format %`.
- LSP настроен только под Python (pylsp); другие языки — добавить по одному.
- Tokyo Night в Vim был нерабочим (Neovim-плагин); здесь при желании
  ставится `folke/tokyonight.nvim` как обычный плагин.
