#!/usr/bin/env bash
# Копирует конфиги из репозитория (data/home/.) в домашний каталог (~/).
# Ничего не устанавливает: только копирование. Запуск из любой папки:
#   ./scripts/setup/neovim.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

cp -r -a "$REPO_ROOT/data/home/." "$HOME/"

echo "Конфиги скопированы в $HOME (~/.config/nvim)"
