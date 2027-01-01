#!/usr/bin/env bash
# Fast replace of the installed Ubuntu Neovim configuration from this repository.
#
#   ./ubuntu/scripts/update-nvim.sh
#   ./ubuntu/scripts/update-nvim.sh --modules core-nvim,ui,search,ide/python
#
# Reuses the saved module list when available and otherwise installs the
# standard Neovim modules. Copies configuration only: no apt packages, tmux
# files, install hooks or plugin sync. The previous configuration is moved to a
# timestamped backup first.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

usage() {
  cat <<'EOF'
Usage: ./ubuntu/scripts/update-nvim.sh [options]

Options:
  --modules A,B       Replace the saved selection with explicit Neovim modules.
                      Dependencies are added automatically.
                      Example: core-nvim,ui,search,ide/python
  -h, --help          Show this help.

With no --modules option, the saved configs module list is reused. If no saved
Neovim modules are found, core-nvim, ui and search are installed.
EOF
}

MODULES_ARG=""
MODULES_ARG_SET=0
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
CONFIG_DIR="$HOME/.config/nvim"

module_has_lua() {
  local dir="$1"
  compgen -G "$dir/*.lua" >/dev/null
}

is_nvim_module() {
  local id="$1" dir
  find_module_manifest "$id" || return 1
  dir="$(dirname "$MANIFEST_PATH")"
  module_has_lua "$dir"
}

state_roots=()
if [ -s "$STATE_FILE" ]; then
  while IFS= read -r raw || [ -n "$raw" ]; do
    id="${raw//[[:space:]]/}"
    [ -n "$id" ] || continue
    if is_nvim_module "$id"; then
      state_roots+=("$id")
    fi
  done < "$STATE_FILE"
fi

roots=()
state_write=0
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
    roots+=("$id")
  done
  if [ "${#roots[@]}" -eq 0 ]; then
    echo "Error: --modules did not name any Neovim modules" >&2
    exit 2
  fi
  state_write=1
elif [ "${#state_roots[@]}" -gt 0 ]; then
  roots=("${state_roots[@]}")
else
  roots=(core-nvim ui search)
  state_write=1
  echo "==> No saved Neovim modules; using standard set: core-nvim ui search"
fi

resolve_modules "${roots[@]}"

state_lines=("${ORDERED_MODULES[@]}")
if [ "$state_write" -eq 1 ] && [ -f "$STATE_FILE" ]; then
  while IFS= read -r raw || [ -n "$raw" ]; do
    id="${raw//[[:space:]]/}"
    [ -n "$id" ] || continue
    find_module_manifest "$id" || continue
    dir="$(dirname "$MANIFEST_PATH")"
    if ! module_has_lua "$dir"; then
      duplicate=0
      for existing in "${state_lines[@]}"; do
        if [ "$existing" = "$id" ]; then
          duplicate=1
          break
        fi
      done
      if [ "$duplicate" -eq 0 ]; then
        state_lines+=("$id")
      fi
    fi
  done < "$STATE_FILE"
fi

mkdir -p "$(dirname "$CONFIG_DIR")"
STAGE="$(mktemp -d "$(dirname "$CONFIG_DIR")/.nvim-update.XXXXXX")"
STATE_TMP=""
cleanup() {
  if [ -n "${STAGE:-}" ] && [ -d "$STAGE" ]; then
    rm -rf "$STAGE"
  fi
  if [ -n "${STATE_TMP:-}" ] && [ -e "$STATE_TMP" ]; then
    rm -f "$STATE_TMP"
  fi
}
trap cleanup EXIT

mkdir -p "$STAGE/lua/modules"
for id in "${ORDERED_MODULES[@]}"; do
  if ! find_module_manifest "$id"; then
    echo "Error: unknown module '$id'" >&2
    exit 1
  fi
  src="$(dirname "$MANIFEST_PATH")"
  dest="$STAGE/lua/modules/$id"
  mkdir -p "$dest"
  copied=0
  for file in "$src"/*.lua; do
    [ -e "$file" ] || continue
    base="$(basename "$file")"
    cp "$file" "$dest/$base"
    copied=1
    if [ "$id" = "core-nvim" ] && [ "$base" = "init.lua" ]; then
      cp "$file" "$STAGE/init.lua"
    fi
  done
  if [ "$copied" -eq 0 ]; then
    echo "Error: module '$id' has no Lua files" >&2
    exit 1
  fi
done
if [ ! -f "$STAGE/init.lua" ]; then
  echo "Error: core-nvim/init.lua was not found" >&2
  exit 1
fi

if [ "$state_write" -eq 1 ]; then
  state_dir="$(dirname "$STATE_FILE")"
  mkdir -p "$state_dir"
  STATE_TMP="$(mktemp "$state_dir/.modules.XXXXXX")"
  printf '%s\n' "${state_lines[@]}" > "$STATE_TMP"
fi

backup_base="$(dirname "$STATE_FILE")/backups/ubuntu/nvim-$(date +%Y%m%d-%H%M%S)"
backup="$backup_base"
suffix=1
while [ -e "$backup" ]; do
  backup="$backup_base-$suffix"
  suffix=$((suffix + 1))
done

backup_created=0
need_state_backup=0
if [ "$state_write" -eq 1 ] && [ -f "$STATE_FILE" ]; then
  need_state_backup=1
fi
if [ -e "$CONFIG_DIR" ] || [ -L "$CONFIG_DIR" ] || [ "$need_state_backup" -eq 1 ]; then
  mkdir -p "$backup"
  if [ -e "$CONFIG_DIR" ] || [ -L "$CONFIG_DIR" ]; then
    mv "$CONFIG_DIR" "$backup/nvim"
    backup_created=1
  fi
  if [ "$need_state_backup" -eq 1 ]; then
    cp -p "$STATE_FILE" "$backup/modules-state"
    backup_created=1
  fi
fi

if ! mv "$STAGE" "$CONFIG_DIR"; then
  if [ -e "$backup/nvim" ] && [ ! -e "$CONFIG_DIR" ]; then
    mv "$backup/nvim" "$CONFIG_DIR"
  fi
  echo "Error: could not install the new Neovim configuration; previous files restored." >&2
  exit 1
fi
STAGE=""

if [ "$state_write" -eq 1 ]; then
  mv -f "$STATE_TMP" "$STATE_FILE"
  STATE_TMP=""
fi

echo "==> Installed Neovim modules: ${ORDERED_MODULES[*]}"
echo "==> Installed config: $CONFIG_DIR"
if [ "$backup_created" -eq 1 ]; then
  echo "==> Backup: $backup"
fi
echo "Restart Neovim to load the updated configuration."
