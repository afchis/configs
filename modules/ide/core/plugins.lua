-- Generic IDE plugins: completion and linting (LSP is built into Neovim).
return {
  { "saghen/blink.cmp", version = "*" }, -- was: asyncomplete.vim
  { "mfussenegger/nvim-lint" },          -- was: ALE; linters are configured per language
}
