#!/usr/bin/env bash
# Install or update the Rust toolchain via rustup.
set -euo pipefail

if ! command -v curl >/dev/null 2>&1; then
  echo "Error: curl is not installed" >&2
  exit 1
fi

# rustup, not apt: apt ships an old rustc and cannot switch toolchains.
# rust-analyzer — LSP for Neovim; clippy — linter; rustfmt — formatter;
# rust-src — std sources for go-to-definition into the standard library.
RUST_COMPONENTS=(rust-analyzer clippy rustfmt rust-src)
CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}"

if [ -x "$CARGO_HOME/bin/rustup" ] || command -v rustup >/dev/null 2>&1; then
  echo "==> rustup already installed, updating stable toolchain"
  [ -f "$CARGO_HOME/env" ] && . "$CARGO_HOME/env"
  rustup update stable
  rustup component add "${RUST_COMPONENTS[@]}"
else
  echo "==> Installing Rust via rustup"
  # -y: non-interactive, default profile, stable toolchain.
  # rustup adds '. "$HOME/.cargo/env"' to ~/.profile and ~/.bashrc itself.
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
    | sh -s -- -y --profile default \
        --component "$(IFS=,; echo "${RUST_COMPONENTS[*]}")"
  . "$CARGO_HOME/env"
fi

rustc --version
cargo --version
