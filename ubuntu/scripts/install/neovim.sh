#!/usr/bin/env bash
# Install the Neovim configuration and sync its plugins.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib.sh
. "$SCRIPT_DIR/../lib.sh"

usage() {
  cat <<'EOF'
Usage: ./ubuntu/scripts/install/neovim.sh [options]

Installs Neovim packages, replaces the active Neovim configuration with the
selected modules, updates module state, and syncs lazy.nvim plugins. The
previous configuration is backed up by update-nvim.sh.

Options:
  --modules A,B       Install explicit Neovim modules and dependencies.
                      Example: core-nvim,ui,search,ide/rust,ide/cpp
  --plan              Show modules and packages without changing anything.
  -h, --help          Show this help.

With no --modules option, the saved Neovim modules are reused. If none are
saved, core-nvim, ui and search are installed.
EOF
}

MODULES_ARG=""
MODULES_ARG_SET=0
PLAN=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --modules)
      MODULES_ARG="${2:?missing value for --modules}"
      MODULES_ARG_SET=1
      shift
      ;;
    --modules=*)
      MODULES_ARG="${1#*=}"
      MODULES_ARG_SET=1
      ;;
    --plan)
      PLAN=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown option '$1'" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/configs/modules"
ROOTS=()

if [ "$MODULES_ARG_SET" -eq 1 ]; then
  if [ -z "${MODULES_ARG//[[:space:],]/}" ]; then
    echo "Error: --modules did not name any Neovim modules" >&2
    exit 2
  fi
  IFS=',' read -r -a requested <<< "$MODULES_ARG"
  for raw in "${requested[@]}"; do
    id="${raw//[[:space:]]/}"
    [ -n "$id" ] || continue
    if ! find_module_manifest "$id"; then
      echo "Error: unknown module '$id'" >&2
      exit 1
    fi
    if ! module_has_lua "$(dirname "$MANIFEST_PATH")"; then
      echo "Error: module '$id' has no Neovim Lua files" >&2
      exit 1
    fi
    ROOTS+=("$id")
  done
  if [ "${#ROOTS[@]}" -eq 0 ]; then
    echo "Error: --modules did not name any Neovim modules" >&2
    exit 2
  fi
elif [ -s "$STATE_FILE" ]; then
  while IFS= read -r raw || [ -n "$raw" ]; do
    id="${raw//[[:space:]]/}"
    [ -n "$id" ] || continue
    if find_module_manifest "$id" && module_has_lua "$(dirname "$MANIFEST_PATH")"; then
      ROOTS+=("$id")
    fi
  done < "$STATE_FILE"
fi

if [ "${#ROOTS[@]}" -eq 0 ]; then
  ROOTS=(core-nvim ui search)
fi

resolve_modules "${ROOTS[@]}"
collect_apt_packages "${ORDERED_MODULES[@]}"

ROOTS_CSV="$(IFS=,; printf '%s' "${ROOTS[*]}")"

if [ "$PLAN" -eq 1 ]; then
  echo "Plan only: no files or packages will be changed."
  echo "Neovim modules in load order: ${ORDERED_MODULES[*]}"
  echo "apt packages: ${APT_PACKAGES[*]:-none}"
  echo "Configuration: replace through update-nvim.sh"
  if [ "${CONFIGS_SKIP_PLUGINS:-0}" = "1" ]; then
    echo "Plugin sync: skipped (CONFIGS_SKIP_PLUGINS=1)"
  else
    echo "Plugin sync: lazy.nvim"
  fi
  exit 0
fi

"$SCRIPT_DIR/apt-base.sh" --modules "$ROOTS_CSV"
"$SCRIPT_DIR/../update-nvim.sh" --modules "$ROOTS_CSV"
sync_neovim_plugins
echo "Done. Neovim configuration and plugins are ready."
