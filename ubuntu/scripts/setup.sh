#!/usr/bin/env bash
# Install the modular tmux/Neovim configuration.
#
#   ./ubuntu/scripts/setup.sh --plan
#   ./ubuntu/scripts/setup.sh --profile minimal
#   ./ubuntu/scripts/setup.sh --profile standard
#   ./ubuntu/scripts/setup.sh --profile standard --auto
#   ./ubuntu/scripts/setup.sh --modules ui,ide/rust
#
# Base modules core-nvim and core-tmux are always included.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

usage() {
  cat <<'EOF'
Usage: ./ubuntu/scripts/setup.sh [options]

Options:
  --plan              Show modules and actions without changing files.
  --profile NAME      minimal | standard | python | rust | cpp | all
                      Default: standard.
  --modules A,B       Explicit module roots instead of a profile.
                      Example: ui,search,ide/python
  --auto              Add language modules whose runtime is already present.
  -h, --help          Show this help.

Profiles:
  minimal   core-nvim, core-tmux
  standard  core-nvim, core-tmux, ui, search
  python    standard + ide/python
  rust      standard + ide/rust
  cpp       standard + ide/cpp
  all       core-nvim, core-tmux, ui, search, ide/python, ide/rust, ide/cpp

The common IDE infrastructure ide/core is added automatically as a dependency.
EOF
}

PROFILE="standard"
MODULES_ARG=""
AUTO=0
PLAN=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --plan)
      PLAN=1
      ;;
    --profile)
      PROFILE="${2:?missing value for --profile}"
      shift
      ;;
    --profile=*)
      PROFILE="${1#*=}"
      ;;
    --modules)
      MODULES_ARG="${2:?missing value for --modules}"
      shift
      ;;
    --modules=*)
      MODULES_ARG="${1#*=}"
      ;;
    --auto)
      AUTO=1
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

case "$PROFILE" in
  minimal|standard|python|rust|cpp|all) ;;
  *)
    echo "Error: unknown profile '$PROFILE'" >&2
    exit 2
    ;;
esac

ROOTS=(core-nvim core-tmux)

if [ -n "$MODULES_ARG" ]; then
  IFS=',' read -r -a extra_modules <<< "$MODULES_ARG"
  for id in "${extra_modules[@]}"; do
    id="${id//[[:space:]]/}"
    [ -n "$id" ] && ROOTS+=("$id")
  done
else
  case "$PROFILE" in
    minimal)
      ;;
    standard)
      ROOTS+=(ui search)
      ;;
    python)
      ROOTS+=(ui search ide/python)
      ;;
    rust)
      ROOTS+=(ui search ide/rust)
      ;;
    cpp)
      ROOTS+=(ui search ide/cpp)
      ;;
    all)
      ROOTS+=(ui search ide/python ide/rust ide/cpp)
      ;;
  esac
fi

if [ "$AUTO" -eq 1 ]; then
  while IFS= read -r id; do
    [ -n "$id" ] && ROOTS+=("$id")
  done < <(detect_modules)
fi

resolve_modules "${ROOTS[@]}"
collect_apt_packages "${ORDERED_MODULES[@]}"

print_plan() {
  local id hooks=()
  for id in "${ORDERED_MODULES[@]}"; do
    if ! find_module_manifest "$id"; then
      echo "Error: unknown module '$id'" >&2
      exit 1
    fi
    if [ -n "$(manifest_raw "$MANIFEST_PATH" install)" ]; then
      hooks+=("$id")
    fi
  done
  echo "Plan only: no files or packages will be changed."
  echo "Profile: $PROFILE"
  [ -n "$MODULES_ARG" ] && echo "Explicit modules: $MODULES_ARG"
  [ "$AUTO" -eq 1 ] && echo "Auto-detection: enabled"
  echo "Modules in load order: ${ORDERED_MODULES[*]}"
  echo "apt packages: ${APT_PACKAGES[*]:-none}"
  echo "Install hooks: ${hooks[*]:-none}"
  echo "State file: ${XDG_STATE_HOME:-$HOME/.local/state}/configs/modules"
}

if [ "$PLAN" -eq 1 ]; then
  print_plan
  exit 0
fi

echo "==> Selected modules: ${ORDERED_MODULES[*]}"
install_apt_packages
install_module_files
write_module_state
run_install_hooks
verify_modules
sync_neovim_plugins

echo "Done. Restart tmux and Neovim to load the new configuration."
