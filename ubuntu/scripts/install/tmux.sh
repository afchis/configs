#!/usr/bin/env bash
# Install tmux, its configuration, TPM and tmux plugins.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib.sh
. "$SCRIPT_DIR/../lib.sh"

usage() {
  cat <<'EOF'
Usage: ./ubuntu/scripts/install/tmux.sh [options]

Installs tmux, copies its configuration, and installs/updates TPM plugins in an
isolated tmux server without interrupting active sessions.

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

MODULE_ID="core-tmux"
if ! find_module_manifest "$MODULE_ID"; then
  echo "Error: unknown module '$MODULE_ID'" >&2
  exit 1
fi
collect_apt_packages "$MODULE_ID"

if [ "$PLAN" -eq 1 ]; then
  echo "Plan only: no files or packages will be changed."
  echo "Module: $MODULE_ID"
  echo "apt packages: ${APT_PACKAGES[*]:-none}"
  echo "Configuration: ~/.tmux.conf, ~/.tmux/keys.conf, ~/.tmux/plugins.conf"
  echo "Install hook: core-tmux"
  exit 0
fi

install_apt_packages
install_tmux_files
run_install_hooks_for "$MODULE_ID"
verify_modules_for "$MODULE_ID"
echo "Done. Restart tmux to load the configuration."
