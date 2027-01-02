#!/usr/bin/env bash
# Verify the C/C++ development tools installed by the module.
set -euo pipefail

if ! command -v clang++ >/dev/null 2>&1 && ! command -v g++ >/dev/null 2>&1; then
  echo "Error: no C++ compiler found (expected clang++ or g++)" >&2
  exit 1
fi

for cmd in clangd clang-format cmake gdb make pkg-config; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: required C/C++ tool is not installed: $cmd" >&2
    exit 1
  fi
done
