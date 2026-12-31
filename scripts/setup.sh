#!/usr/bin/env bash
# First-run setup of a fresh environment (Ubuntu / WSL):
#   1) checks the base apt packages Neovim and tmux need, installs the missing ones;
#   2) copies configs and plugins from the repository into ~;
#   3) installs tmux plugins (TPM) and Neovim plugins (lazy.nvim) from GitHub.
# Run from any directory:
#   ./scripts/setup.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

sudo=""
if [ "$(id -u)" -ne 0 ]; then sudo="sudo"; fi

# --- 1. Base packages ---------------------------------------------------
# neovim, tmux — the editor and the multiplexer themselves;
# fzf, ripgrep — search; git — downloading plugins.
PACKAGES=(tmux neovim fzf ripgrep git)
missing=()
for pkg in "${PACKAGES[@]}"; do
  dpkg -s "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done

if [ "${#missing[@]}" -gt 0 ]; then
  echo "==> Installing packages: ${missing[*]}"
  $sudo apt update
  $sudo apt install -y "${missing[@]}"
else
  echo "==> Base packages already installed: ${PACKAGES[*]}"
fi

# --- 2. Configs and plugins from the repository -------------------------
echo "==> Copying data/home/ to $HOME"
cp -r -a "$REPO_ROOT/data/home/." "$HOME/"

# --- 3. tmux plugins (TPM) ----------------------------------------------
echo "==> Installing tmux plugins"
cleanup() { tmux kill-session -t tpm-setup 2>/dev/null || true; }
trap cleanup EXIT
tmux new-session -d -s tpm-setup
tmux source-file "$HOME/.tmux.conf"
sleep 1
"$HOME/.tmux/plugins/tpm/bin/install_plugins"

# --- 4. Neovim plugins (lazy.nvim) --------------------------------------
echo "==> Installing Neovim plugins"
nvim --headless "+Lazy! sync" +qa

echo "Done."
