#!/usr/bin/env bash
# Shared helpers for module resolution, installation and state.

PLATFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODULES_DIR="$PLATFORM_DIR/modules"

manifest_raw() {
  local file="$1" key="$2"
  awk -v key="$key" '
    index($0, key ":") == 1 {
      sub("^" key ":[[:space:]]*", "")
      print
      exit
    }
  ' "$file"
}

manifest_list() {
  local file="$1" key="$2" raw item
  raw="$(manifest_raw "$file" "$key")"
  raw="${raw#[}"
  raw="${raw%]}"
  raw="${raw//,/ }"
  for item in $raw; do
    printf '%s\n' "$item"
  done
}

module_has_lua() {
  local dir="$1"
  compgen -G "$dir/*.lua" >/dev/null
}

MANIFEST_PATH=""

# Find a module by logical id anywhere under modules/ (directories may be grouped).
find_module_manifest() {
  local wanted="$1" manifest id
  MANIFEST_PATH=""
  while IFS= read -r manifest; do
    id="$(manifest_raw "$manifest" id)"
    if [ "$id" = "$wanted" ]; then
      MANIFEST_PATH="$manifest"
      return 0
    fi
  done < <(find "$MODULES_DIR" -name module.yaml | sort)
  return 1
}

ORDERED_MODULES=()
APT_PACKAGES=()
declare -gA _visited_modules=()
declare -gA _visiting_modules=()

resolve_visit() {
  local id="$1" manifest dep
  if [[ -n "${_visited_modules[$id]:-}" ]]; then
    return 0
  fi
  if [[ -n "${_visiting_modules[$id]:-}" ]]; then
    echo "Error: dependency cycle involving module '$id'" >&2
    exit 1
  fi
  if ! find_module_manifest "$id"; then
    echo "Error: unknown module '$id'" >&2
    exit 1
  fi
  manifest="$MANIFEST_PATH"
  _visiting_modules[$id]=1
  while IFS= read -r dep; do
    [ -n "$dep" ] && resolve_visit "$dep"
  done < <(manifest_list "$manifest" requires)
  unset "_visiting_modules[$id]"
  _visited_modules[$id]=1
  ORDERED_MODULES+=("$id")
}

resolve_modules() {
  local id
  ORDERED_MODULES=()
  _visited_modules=()
  _visiting_modules=()
  for id in "$@"; do
    resolve_visit "$id"
  done
}

detect_modules() {
  local manifest id cmds cmd found
  while IFS= read -r manifest; do
    id="$(manifest_raw "$manifest" id)"
    [ -z "$id" ] && continue
    cmds="$(manifest_list "$manifest" detect_any)"
    [ -z "$cmds" ] && continue
    found=0
    while IFS= read -r cmd; do
      [ -z "$cmd" ] && continue
      if command -v "$cmd" >/dev/null 2>&1; then
        found=1
        break
      fi
    done <<< "$cmds"
    if [ "$found" -eq 1 ]; then
      printf '%s\n' "$id"
    fi
  done < <(find "$MODULES_DIR" -name module.yaml | sort)
}

collect_apt_packages() {
  local id manifest pkg
  local -A seen=()
  APT_PACKAGES=()
  for id in "$@"; do
    if ! find_module_manifest "$id"; then
      echo "Error: unknown module '$id'" >&2
      exit 1
    fi
    manifest="$MANIFEST_PATH"
    while IFS= read -r pkg; do
      [ -z "$pkg" ] && continue
      if [ -z "${seen[$pkg]:-}" ]; then
        seen[$pkg]=1
        APT_PACKAGES+=("$pkg")
      fi
    done < <(manifest_list "$manifest" apt)
  done
}

install_apt_packages() {
  local pkg missing=() apt_cmd
  if [ "${CONFIGS_SKIP_APT:-0}" = "1" ]; then
    echo "==> Skipping package installation (CONFIGS_SKIP_APT=1)"
    return 0
  fi
  for pkg in "${APT_PACKAGES[@]}"; do
    if command -v dpkg >/dev/null 2>&1 && dpkg -s "$pkg" >/dev/null 2>&1; then
      continue
    fi
    missing+=("$pkg")
  done
  if [ "${#missing[@]}" -eq 0 ]; then
    echo "==> Packages already installed: ${APT_PACKAGES[*]:-none}"
    return 0
  fi
  echo "==> Installing packages: ${missing[*]}"
  apt_cmd=(apt)
  if [ "$(id -u)" -ne 0 ]; then
    apt_cmd=(sudo apt)
  fi
  "${apt_cmd[@]}" update
  "${apt_cmd[@]}" install -y "${missing[@]}"
}

install_module_files() {
  local id src dest file base
  mkdir -p "$HOME/.config/nvim/lua/modules"
  rm -rf "$HOME/.config/nvim/lua/modules"
  mkdir -p "$HOME/.config/nvim/lua/modules"

  for id in "${ORDERED_MODULES[@]}"; do
    if ! find_module_manifest "$id"; then
      echo "Error: unknown module '$id'" >&2
      exit 1
    fi
    src="$(dirname "$MANIFEST_PATH")"
    if [ "$id" = "core-tmux" ]; then
      install_tmux_files
    fi
    dest="$HOME/.config/nvim/lua/modules/$id"
    mkdir -p "$dest"
    for file in "$src"/*.lua; do
      [ -e "$file" ] || continue
      base="$(basename "$file")"
      cp -f "$file" "$dest/$base"
      if [ "$id" = "core-nvim" ] && [ "$base" = "init.lua" ]; then
        cp -f "$file" "$HOME/.config/nvim/init.lua"
      fi
    done
  done
}

install_tmux_files() {
  local src
  if ! find_module_manifest "core-tmux"; then
    echo "Error: unknown module 'core-tmux'" >&2
    return 1
  fi
  src="$(dirname "$MANIFEST_PATH")"
  mkdir -p "$HOME/.tmux"
  [ -f "$src/tmux.conf" ] && cp -f "$src/tmux.conf" "$HOME/.tmux.conf"
  [ -f "$src/keys.conf" ] && cp -f "$src/keys.conf" "$HOME/.tmux/keys.conf"
  [ -f "$src/plugins.conf" ] && cp -f "$src/plugins.conf" "$HOME/.tmux/plugins.conf"
}

write_module_state() {
  local state_dir
  state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/configs"
  mkdir -p "$state_dir"
  printf '%s\n' "${ORDERED_MODULES[@]}" > "$state_dir/modules"
}

run_install_hooks_for() {
  local id manifest dir install script
  for id in "$@"; do
    if ! find_module_manifest "$id"; then
      echo "Error: unknown module '$id'" >&2
      exit 1
    fi
    manifest="$MANIFEST_PATH"
    dir="$(dirname "$manifest")"
    install="$(manifest_raw "$manifest" install)"
    [ -z "$install" ] && continue
    if [ "${CONFIGS_SKIP_TOOLS:-0}" = "1" ]; then
      echo "==> Skipping install hook for $id (CONFIGS_SKIP_TOOLS=1)"
      continue
    fi
    script="$dir/$install"
    if [ ! -f "$script" ]; then
      echo "Error: install hook not found for $id: $install" >&2
      exit 1
    fi
    echo "==> Running install hook for $id"
    (cd "$dir" && bash "$script")
  done
}

run_install_hooks() {
  run_install_hooks_for "${ORDERED_MODULES[@]}"
}

verify_modules_for() {
  local id manifest cmd failures=0
  if [ "${CONFIGS_SKIP_TOOLS:-0}" = "1" ]; then
    echo "==> Skipping tool verification (CONFIGS_SKIP_TOOLS=1)"
    return 0
  fi
  for id in "$@"; do
    if ! find_module_manifest "$id"; then
      echo "Error: unknown module '$id'" >&2
      exit 1
    fi
    manifest="$MANIFEST_PATH"
    while IFS= read -r cmd; do
      [ -z "$cmd" ] && continue
      if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing command for $id: $cmd" >&2
        failures=1
      fi
    done < <(manifest_list "$manifest" verify)
  done
  if [ "$failures" -ne 0 ]; then
    return 1
  fi
  echo "==> All selected module tools are available"
}

verify_modules() {
  verify_modules_for "${ORDERED_MODULES[@]}"
}

sync_neovim_plugins() {
  if [ "${CONFIGS_SKIP_PLUGINS:-0}" = "1" ]; then
    echo "==> Skipping Neovim plugin sync (CONFIGS_SKIP_PLUGINS=1)"
    return 0
  fi
  if ! command -v nvim >/dev/null 2>&1; then
    echo "==> Neovim is not installed; skipping plugin sync"
    return 0
  fi
  echo "==> Installing Neovim plugins"
  nvim --headless "+Lazy! sync" +qa
}
