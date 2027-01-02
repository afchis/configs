#!/usr/bin/env bash
# Install the C++ toolchain and verify it.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib.sh
. "$SCRIPT_DIR/../lib.sh"

usage() {
  cat <<'EOF'
Usage: ./ubuntu/scripts/install/cpp.sh [options]

Installs the C++ packages declared by the ide/cpp module and verifies the
required commands. Neovim LSP configuration is installed separately by
neovim.sh.

Options:
  --plan              Show packages and actions without changing anything.
  -h, --help          Show this help.
EOF
}

PLAN=0
while [ "$#" -gt 0 ]; do
  case "$1" in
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

MODULE_ID="ide/cpp"
if ! find_module_manifest "$MODULE_ID"; then
  echo "Error: unknown module '$MODULE_ID'" >&2
  exit 1
fi
collect_apt_packages "$MODULE_ID"

if [ "$PLAN" -eq 1 ]; then
  echo "Plan only: no packages will be installed."
  echo "Module: $MODULE_ID"
  echo "apt packages: ${APT_PACKAGES[*]:-none}"
  echo "Install hook: ide/cpp"
  exit 0
fi

install_apt_packages
run_install_hooks_for "$MODULE_ID"
verify_modules_for "$MODULE_ID"
echo "Done. C++ tools are available."
