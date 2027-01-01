#!/usr/bin/env bash
# Verify the lightweight C/C++ tooling: a compiler plus clangd and clang-format.
set -euo pipefail

if ! command -v clang++ >/dev/null 2>&1 && ! command -v g++ >/dev/null 2>&1; then
  echo "Error: no C++ compiler found (expected clang++ or g++)" >&2
  exit 1
fi

if ! command -v clangd >/dev/null 2>&1; then
  echo "Error: clangd is not installed" >&2
  exit 1
fi

if ! command -v clang-format >/dev/null 2>&1; then
  echo "Error: clang-format is not installed" >&2
  exit 1
fi
