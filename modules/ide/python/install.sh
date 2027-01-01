#!/usr/bin/env bash
# Install Python LSP and linter tools with pipx.
set -euo pipefail

if ! command -v python3 >/dev/null 2>&1; then
  echo "Error: python3 is not installed" >&2
  exit 1
fi

if ! command -v pipx >/dev/null 2>&1; then
  echo "Error: pipx is not installed" >&2
  exit 1
fi

if ! command -v pylsp >/dev/null 2>&1; then
  echo "==> Installing python-lsp-server with pipx"
  pipx install python-lsp-server
fi

if ! command -v ruff >/dev/null 2>&1; then
  echo "==> Installing ruff with pipx"
  pipx install ruff
fi
