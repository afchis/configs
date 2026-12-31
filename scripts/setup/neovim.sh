#!/usr/bin/env bash
# Установка Neovim-конфигурации и её плагинов (аналог old/setup.sh, только для Neovim).
# Запускать из любой папки: ./scripts/setup/neovim.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_ROOT/data/home/.config/nvim"
DEST="$HOME/.config/nvim"

sudo=""
if [ "$(id -u)" -ne 0 ]; then sudo="sudo"; fi

echo "==> Системные пакеты: neovim, fzf, ripgrep, git, curl"
$sudo apt-get update -qq
$sudo apt-get install -y neovim fzf ripgrep git curl

echo "==> Python-инструменты: python-lsp-server и ruff"
if ! python3 -m pip install --user python-lsp-server ruff 2>/dev/null; then
  python3 -m pip install --user --break-system-packages python-lsp-server ruff
fi

echo "==> Копирование конфигурации: $SRC -> $DEST"
mkdir -p "$DEST"
cp -a "$SRC/." "$DEST/"

echo "==> Установка плагинов (lazy.nvim скачает их с GitHub)"
nvim --headless "+Lazy! sync" +qa

echo "Готово. Запустите: nvim"
