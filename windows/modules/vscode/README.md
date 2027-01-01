# VS Code

Selected Windows VS Code settings for Vim and tmux workflows.

## Source

Extracted read-only from the Windows VS Code user configuration:

- `%APPDATA%\Code\User\settings.json`
- `%APPDATA%\Code\User\keybindings.json`
- `%USERPROFILE%\.vscode\extensions\extensions.json`

Installed extensions relevant to this module:

- `stephlin.vscode-tmux-keybinding` 1.0.0
- `vscodevim.vim` 1.33.1

## Files

- `settings.json` — selected Vim and tmux settings.
- `keybindings.json` — keybindings related to Vim, tmux and terminal navigation.
- `extensions.json` — installed Vim and tmux extension versions.

The source files contain other VS Code settings as well. Merge these entries into
the corresponding VS Code user files rather than replacing the whole files.

There were no explicit `tmuxKeybinding.*` entries in the source
`settings.json`. The effective defaults exposed by the installed tmux extension
(`enableCtrlBPrefix: true`, `enableCtrlAPrefix: false`) are recorded explicitly
in `settings.json`.
