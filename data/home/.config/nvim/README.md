# Neovim: минимальная конфигурация

Аналог старого `~/.vimrc` из ветки `old`, переписанный под Neovim.
Требуется Neovim 0.11+ (в Ubuntu 26.04 из apt ставится 0.11.6).

## Как поставить

```bash
sudo apt install neovim fzf ripgrep
# конфиг
cp -r data/home/.config/nvim ~/.config/nvim
```

Языковые серверы и линтер ставятся отдельно (не плагинами):

```bash
pip install python-lsp-server      # pylsp для LSP
pip install ruff                   # или uv tool install ruff
```

При первом запуске `nvim` сам скачает lazy.nvim и плагины из `lua/plugins.lua`.
Для иконок нужен Nerd Font в терминале. Для `clipboard=unnamedplus` в WSL
нужен `win32yank` (или wl-clipboard в WSLg).

## Что соответствует старому конфигу

| Было в Vim | Стало в Neovim | Плагин |
|--|--|--|
| vim-airline + vim-airline-themes | lualine.nvim | да |
| vim-devicons | nvim-web-devicons | да |
| dracula / gruvbox / ... | gruvbox.nvim (рабочий вариант, тема не закреплена) | да |
| vim-lsp + asyncomplete + vim-lsp-settings + asyncomplete-lsp | встроенный LSP + pylsp, дополнение blink.cmp | частично |
| ale | nvim-lint + ruff | да |
| vim-surround | nvim-surround | да |
| fzf + fzf.vim | fzf-lua | да |
| vim-commentary | встроенное `gc` / `gcc` | нет |
| vim-floaterm | встроенный `:terminal` | нет |
| nerdtree | встроенный netrw (`:Ex`) | нет |
| vim-polyglot | встроенные filetype-плагины Neovim | нет |
| vim-tmux-navigator | Ctrl-h/j/k/l только в окнах Neovim; для tmux — настройка tmux | нет |
| indentLine | не заменено (есть `listchars`/colorcolumn) | нет |

## Клавиши

- `<leader>` — обратный слэш, как раньше.
- `jk` / `kj` — выход из insert mode.
- `<space>` — фолд (za).
- `Ctrl-h/j/k/l` — переход между окнами Neovim.
- `gd`, `gi`, `gr` — переход к определению, реализации, ссылкам (LSP).
- `K` — hover, `<leader>rn` — rename, `<leader>ca` — code action.
- `[d` / `]d` — диагностики, `gl` — текст диагностики.
- `<leader>ff` — файлы, `<leader>fg` — поиск по содержимому,
  `<leader>fb` — буферы, `<leader>fc` — коммиты git.

## Отличия от старого workflow

- Автоформатирования при сохранении нет (старый ALE делал fix on save).
  При необходимости: `:!ruff format %` или добавить `conform.nvim` позже.
- LSP настроен только под Python (pylsp). Другие языки — добавить по одному.
- Темы: Tokyo Night в Vim был нерабочим (Neovim-плагин); здесь при желании
  ставится `folke/tokyonight.nvim` как обычный Neovim-плагин.
