#!/usr/bin/env bash
# Clean re-apply of the Neovim and tmux setup from the repository:
#   1) removes the current Neovim config, plugins, data and cache;
#   2) removes the current tmux config and everything in ~/.tmux
#      (including already installed tmux plugins and resurrect sessions);
#   3) runs scripts/setup.sh to install packages, copy configs and install plugins.
# Use it when the environment is broken or must match the repository exactly.
# Run from any directory:
#   ./scripts/reset.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> Removing Neovim config, plugins, data and cache"
rm -rf \
  "$HOME/.config/nvim" \
  "$HOME/.local/share/nvim" \
  "$HOME/.local/state/nvim" \
  "$HOME/.cache/nvim"

echo "==> Removing tmux config and plugins"
rm -rf \
  "$HOME/.tmux.conf" \
  "$HOME/.tmux"

# Packages, configs from data/home/, TPM plugins and lazy.nvim plugins.
"$REPO_ROOT/scripts/setup.sh"

echo "Clean setup applied. Restart tmux (exit all sessions or 'tmux kill-server') and Neovim."
