#!/usr/bin/env bash
# Install the apt packages needed by the base editor modules.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib.sh
. "$SCRIPT_DIR/../lib.sh"

usage() {
  cat <<'EOF'
Usage: ./ubuntu/scripts/install/apt-base.sh [options]

Installs apt packages only; configuration files and Neovim plugins are not
changed.

Options:
  --modules A,B       Resolve dependencies and install apt packages for these
                      module roots instead of the base set.
  --plan              Show packages without changing anything.
  -h, --help          Show this help.

Base modules: core-nvim, core-tmux, ui, search.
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

ROOTS=()
if [ "$MODULES_ARG_SET" -eq 1 ]; then
  if [ -z "${MODULES_ARG//[[:space:],]/}" ]; then
    echo "Error: --modules did not name any modules" >&2
    exit 2
  fi
  IFS=',' read -r -a requested <<< "$MODULES_ARG"
  for raw in "${requested[@]}"; do
    id="${raw//[[:space:]]/}"
    [ -n "$id" ] && ROOTS+=("$id")
  done
else
  ROOTS=(core-nvim core-tmux ui search)
fi

if [ "${#ROOTS[@]}" -eq 0 ]; then
  echo "Error: no modules selected" >&2
  exit 2
fi

resolve_modules "${ROOTS[@]}"
collect_apt_packages "${ORDERED_MODULES[@]}"

if [ "$PLAN" -eq 1 ]; then
  echo "Plan only: no packages will be installed."
  echo "Modules in load order: ${ORDERED_MODULES[*]}"
  echo "apt packages: ${APT_PACKAGES[*]:-none}"
  exit 0
fi

install_apt_packages
echo "Done. Apt packages are ready."
