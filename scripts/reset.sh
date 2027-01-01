#!/usr/bin/env bash
# Clean re-apply of the tmux and Neovim configuration.
# Removes configs, Neovim plugins/data/cache and tmux config/plugins, then
# runs setup.sh with the previously enabled modules. Toolchains such as
# Rust, Python packages and compilers are left untouched.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/configs/modules"
SAVED=""
if [ -f "$STATE_FILE" ]; then
  SAVED="$(awk 'NF && $1 !~ /^#/ {print}' "$STATE_FILE" | paste -sd, -)"
fi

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

if [ -n "$SAVED" ]; then
  "$REPO_ROOT/scripts/setup.sh" --modules "$SAVED" "$@"
else
  "$REPO_ROOT/scripts/setup.sh" "$@"
fi

echo "Clean setup applied. Restart tmux and Neovim."
