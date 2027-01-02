#!/usr/bin/env bash
# Install the modular tmux/Neovim configuration.
#
#   ./ubuntu/scripts/setup.sh --plan
#   ./ubuntu/scripts/setup.sh
#   ./ubuntu/scripts/setup.sh --profile minimal
#   ./ubuntu/scripts/setup.sh --profile standard
#   ./ubuntu/scripts/setup.sh --profile standard --auto
#   ./ubuntu/scripts/setup.sh --modules ui,ide/rust
#
# Base modules core-nvim and core-tmux are always included. The default
# standard profile also includes Python, Rust and C++ development tools.
# Rust is installed through rustup by the ide/rust hook, not through apt.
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
  standard  core-nvim, core-tmux, ui, search, ide/python, ide/rust, ide/cpp
  python    core-nvim, core-tmux, ui, search, ide/python
  rust      core-nvim, core-tmux, ui, search, ide/rust
  cpp       core-nvim, core-tmux, ui, search, ide/cpp
  all       core-nvim, core-tmux, ui, search, ide/python, ide/rust, ide/cpp

The common IDE infrastructure ide/core is added automatically as a dependency.
Rust (ide/rust) is installed through rustup, not apt; apt provides build
prerequisites only.
Individual steps are in ubuntu/scripts/install/ and can be run separately.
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
      ROOTS+=(ui search ide/python ide/rust ide/cpp)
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
INSTALL_DIR="$SCRIPT_DIR/install"
MODULES_CSV="$(IFS=,; printf '%s' "${ORDERED_MODULES[*]}")"

NEOVIM_ROOTS=()
HAS_TMUX=0
HAS_CPP=0
HAS_RUST=0
HAS_PYTHON=0
for id in "${ORDERED_MODULES[@]}"; do
  if ! find_module_manifest "$id"; then
    echo "Error: unknown module '$id'" >&2
    exit 1
  fi
  case "$id" in
    core-tmux) HAS_TMUX=1 ;;
    ide/cpp) HAS_CPP=1 ;;
    ide/rust) HAS_RUST=1 ;;
    ide/python) HAS_PYTHON=1 ;;
  esac
  if module_has_lua "$(dirname "$MANIFEST_PATH")"; then
    NEOVIM_ROOTS+=("$id")
  fi
done

"$INSTALL_DIR/apt-base.sh" --modules "$MODULES_CSV"
if [ "$HAS_TMUX" -eq 1 ]; then
  "$INSTALL_DIR/tmux.sh"
fi
if [ "$HAS_CPP" -eq 1 ]; then
  "$INSTALL_DIR/cpp.sh"
fi
if [ "$HAS_RUST" -eq 1 ]; then
  "$INSTALL_DIR/rust.sh"
fi
if [ "$HAS_PYTHON" -eq 1 ]; then
  "$INSTALL_DIR/python.sh"
fi
if [ "${#NEOVIM_ROOTS[@]}" -gt 0 ]; then
  NEOVIM_CSV="$(IFS=,; printf '%s' "${NEOVIM_ROOTS[*]}")"
  "$INSTALL_DIR/neovim.sh" --modules "$NEOVIM_CSV"
fi
write_module_state
verify_modules

echo "Done. Restart tmux and Neovim to load the new configuration."
