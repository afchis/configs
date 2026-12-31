#!/usr/bin/env bash
# Первичная настройка нового окружения (Ubuntu / WSL):
#   1) проверяет базовые apt-пакеты для работы Neovim и tmux, ставит недостающие;
#   2) копирует конфиги и плагины из репозитория в ~;
#   3) доустанавливает плагины tmux (TPM) и Neovim (lazy.nvim) с GitHub.
#   ./scripts/setup.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

sudo=""
if [ "$(id -u)" -ne 0 ]; then sudo="sudo"; fi

# --- 1. Базовые пакеты -------------------------------------------------
# neovim, tmux — сами редактор и мультиплексор;
# fzf, ripgrep — поиск; git — скачивание плагинов.
PACKAGES=(tmux neovim fzf ripgrep git)
missing=()
for pkg in "${PACKAGES[@]}"; do
  dpkg -s "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done

if [ "${#missing[@]}" -gt 0 ]; then
  echo "==> Ставлю пакеты: ${missing[*]}"
  $sudo apt update
  $sudo apt install -y "${missing[@]}"
else
  echo "==> Базовые пакеты уже на месте: ${PACKAGES[*]}"
fi

# --- 2. Конфиги и плагины из репозитория -------------------------------
echo "==> Копирую data/home/ в $HOME"
cp -r -a "$REPO_ROOT/data/home/." "$HOME/"

# --- 3. Плагины tmux (TPM) ---------------------------------------------
echo "==> Ставлю плагины tmux"
cleanup() { tmux kill-session -t tpm-setup 2>/dev/null || true; }
trap cleanup EXIT
tmux new-session -d -s tpm-setup
tmux source-file "$HOME/.tmux.conf"
sleep 1
"$HOME/.tmux/plugins/tpm/bin/install_plugins"

# --- 4. Плагины Neovim (lazy.nvim) -------------------------------------
echo "==> Ставлю плагины Neovim"
nvim --headless "+Lazy! sync" +qa

echo "Готово."
