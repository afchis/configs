#!/usr/bin/env bash
# Install TPM if missing and install the configured tmux plugins.
set -euo pipefail

if ! command -v tmux >/dev/null 2>&1; then
  echo "Error: tmux is not installed" >&2
  exit 1
fi

TPM_DIR="$HOME/.tmux/plugins/tpm"
if [ ! -d "$TPM_DIR" ]; then
  echo "==> Installing TPM into $TPM_DIR"
  mkdir -p "$(dirname "$TPM_DIR")"
  git clone --depth 1 https://github.com/tmux-plugins/tpm "$TPM_DIR"
fi

if [ ! -f "$HOME/.tmux.conf" ]; then
  echo "Error: $HOME/.tmux.conf is missing" >&2
  exit 1
fi

echo "==> Installing tmux plugins"
tmux -L configs-setup kill-server 2>/dev/null || true
# Skip ~/.tmux.conf: it starts TPM in the background, which can outlive this
# server and keep respawning new ones. TPM reads the plugin list from the file.
tmux -L configs-setup -f /dev/null new-session -d -s tpm-setup
tmux -L configs-setup set-environment -g TMUX_PLUGIN_MANAGER_PATH "$HOME/.tmux/plugins/"
tmux -L configs-setup run-shell "$TPM_DIR/bin/install_plugins"
tmux -L configs-setup kill-server 2>/dev/null || true
