# Windows scripts

## Setup

After extracting the repository ZIP, double-click `windows\scripts\setup.cmd`.
The launcher runs PowerShell and pauses so errors stay visible. From a terminal,
the same installer can be started from the repository root with:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\setup.ps1
```

The script installs the available Windows configuration modules for the current
user:

- Windows Terminal `settings.json` is restored from the module snapshot.
- PowerToys Keyboard Manager `default.json` and `settings.json` are restored
  from the module snapshots. Exit PowerToys before running the script.
- VS Code `settings.json` is merged by top-level setting name: module entries
  replace matching entries and all unrelated settings remain.
- VS Code `keybindings.json` is merged by exact entry: existing bindings stay in
  place and missing module bindings are appended once.

Existing target files are copied to a timestamped backup directory under
`%LOCALAPPDATA%\configs\backups\windows\` before modification. Use `-BackupRoot`
to choose another backup directory. VS Code files are JSONC; comments and
formatting are normalized only when a file actually has to be rewritten, and
the original remains in the backup.

`windows/modules/vscode/extensions.json` records extension versions and is not
installed by this script.

Optional parameters `-LocalAppData` and `-AppData` override the standard profile
paths for testing. `-SkipProcessCheck` skips the PowerToys running check for
tests.
