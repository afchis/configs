<#
.SYNOPSIS
Install the available Windows configuration modules for the current user.

.DESCRIPTION
Installs Windows Terminal and PowerToys Keyboard Manager snapshots, and merges
the selected VS Code settings and keybindings into existing user files.
Existing targets are backed up before any change. VS Code JSONC files are
merged semantically; if a file must be rewritten, comments and formatting in
that file are normalized and the original remains in the backup directory.

.PARAMETER LocalAppData
Override %LOCALAPPDATA%. Intended for testing.

.PARAMETER AppData
Override %APPDATA%. Intended for testing.

.PARAMETER BackupRoot
Directory for backups. Defaults to a timestamped directory under
%LOCALAPPDATA%\configs\backups\windows.

.PARAMETER SkipProcessCheck
Skip the PowerToys running check. Intended for testing.

.EXAMPLE
powershell -ExecutionPolicy Bypass -File .\windows\scripts\setup.ps1
#>

[CmdletBinding()]
param(
    [string]$LocalAppData = $env:LOCALAPPDATA,
    [string]$AppData = $env:APPDATA,
    [string]$BackupRoot,
    [switch]$SkipProcessCheck
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($LocalAppData)) {
    throw 'LOCALAPPDATA is not set; pass -LocalAppData explicitly.'
}
if ([string]::IsNullOrWhiteSpace($AppData)) {
    throw 'APPDATA is not set; pass -AppData explicitly.'
}

$script:BackupRootPath = $null
$script:BackupCreated = $false

function Read-Utf8Text {
    param([string]$Path)
    return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
}

function Write-Utf8TextAtomic {
    param(
        [string]$Path,
        [string]$Content
    )

    $directory = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }

    $tempPath = Join-Path $directory ('.' + [System.IO.Path]::GetFileName($Path) + '.' + [Guid]::NewGuid().ToString('N') + '.tmp')
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($tempPath, $Content, $encoding)

    try {
        if (Test-Path -LiteralPath $Path) {
            [System.IO.File]::Replace($tempPath, $Path, [NullString]::Value)
        }
        else {
            [System.IO.File]::Move($tempPath, $Path)
        }
    }
    finally {
        if (Test-Path -LiteralPath $tempPath) {
            Remove-Item -LiteralPath $tempPath -Force
        }
    }
}

function ConvertFrom-Jsonc {
    param(
        [string]$Text,
        [string]$Path
    )

    $withoutComments = New-Object System.Text.StringBuilder
    $inString = $false
    $escaped = $false
    $i = 0

    while ($i -lt $Text.Length) {
        $character = $Text[$i]
        if ($inString) {
            [void]$withoutComments.Append($character)
            if ($escaped) {
                $escaped = $false
            }
            elseif ($character -eq '\') {
                $escaped = $true
            }
            elseif ($character -eq '"') {
                $inString = $false
            }
            $i++
            continue
        }

        if ($character -eq '"') {
            $inString = $true
            [void]$withoutComments.Append($character)
            $i++
            continue
        }

        if ($character -eq '/' -and ($i + 1) -lt $Text.Length) {
            $next = $Text[$i + 1]
            if ($next -eq '/') {
                $i += 2
                while ($i -lt $Text.Length -and $Text[$i] -ne "`n" -and $Text[$i] -ne "`r") {
                    $i++
                }
                continue
            }
            if ($next -eq '*') {
                $i += 2
                $closed = $false
                while (($i + 1) -lt $Text.Length) {
                    if ($Text[$i] -eq '*' -and $Text[$i + 1] -eq '/') {
                        $i += 2
                        $closed = $true
                        break
                    }
                    $i++
                }
                if (-not $closed) {
                    throw "Unterminated block comment in $Path"
                }
                continue
            }
        }

        [void]$withoutComments.Append($character)
        $i++
    }

    $source = $withoutComments.ToString()
    $clean = New-Object System.Text.StringBuilder
    $inString = $false
    $escaped = $false

    for ($i = 0; $i -lt $source.Length; $i++) {
        $character = $source[$i]
        if ($inString) {
            [void]$clean.Append($character)
            if ($escaped) {
                $escaped = $false
            }
            elseif ($character -eq '\') {
                $escaped = $true
            }
            elseif ($character -eq '"') {
                $inString = $false
            }
            continue
        }

        if ($character -eq '"') {
            $inString = $true
            [void]$clean.Append($character)
            continue
        }

        if ($character -eq ',') {
            $nextIndex = $i + 1
            while ($nextIndex -lt $source.Length -and [char]::IsWhiteSpace($source[$nextIndex])) {
                $nextIndex++
            }
            if ($nextIndex -lt $source.Length -and ($source[$nextIndex] -eq '}' -or $source[$nextIndex] -eq ']')) {
                continue
            }
        }

        [void]$clean.Append($character)
    }

    $json = $clean.ToString()
    if ([string]::IsNullOrWhiteSpace($json)) {
        return $null
    }

    try {
        $parsed = ConvertFrom-Json -InputObject $json
        return ,$parsed
    }
    catch {
        throw "Invalid JSON in ${Path}: $($_.Exception.Message)"
    }
}

function ConvertTo-CanonicalJson {
    param($Value)

    if ($null -eq $Value) {
        return 'null'
    }

    if ($Value -is [System.Management.Automation.PSCustomObject]) {
        $names = @($Value.PSObject.Properties | ForEach-Object { $_.Name } | Sort-Object)
        $parts = @()
        foreach ($name in $names) {
            $property = $Value.PSObject.Properties[$name]
            $keyJson = ConvertTo-Json -InputObject $name -Compress
            $valueJson = ConvertTo-CanonicalJson $property.Value
            $parts += ($keyJson + ':' + $valueJson)
        }
        return ('{' + ($parts -join ',') + '}')
    }

    if ($Value -is [System.Collections.IEnumerable] -and -not ($Value -is [string])) {
        $parts = @()
        foreach ($item in $Value) {
            $parts += (ConvertTo-CanonicalJson $item)
        }
        return ('[' + ($parts -join ',') + ']')
    }

    return (ConvertTo-Json -InputObject $Value -Compress -Depth 50)
}

function Backup-TargetFile {
    param(
        [string]$Path,
        [string]$Label
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return
    }

    $backupPath = Join-Path $script:BackupRootPath $Label
    $backupDirectory = Split-Path -Parent $backupPath
    if (-not (Test-Path -LiteralPath $backupDirectory)) {
        New-Item -ItemType Directory -Path $backupDirectory -Force | Out-Null
    }
    Copy-Item -LiteralPath $Path -Destination $backupPath -Force
    $script:BackupCreated = $true
    Write-Host "Backup: $Path -> $backupPath"
}

function Assert-JsonObject {
    param(
        $Value,
        [string]$Path
    )
    if ($Value -isnot [System.Management.Automation.PSCustomObject]) {
        throw "Expected a JSON object in $Path"
    }
}

function Assert-JsonArray {
    param(
        $Value,
        [string]$Path
    )
    if ($Value -isnot [System.Array]) {
        throw "Expected a JSON array in $Path"
    }
}

function Install-SnapshotFile {
    param(
        [string]$Source,
        [string]$Target,
        [string]$BackupLabel
    )

    $sourceText = Read-Utf8Text $Source
    if (Test-Path -LiteralPath $Target -PathType Leaf) {
        $targetText = Read-Utf8Text $Target
        if ($sourceText -ceq $targetText) {
            Write-Host "Already up to date: $Target"
            return
        }
        Backup-TargetFile -Path $Target -Label $BackupLabel
    }

    Write-Utf8TextAtomic -Path $Target -Content $sourceText
    Write-Host "Installed: $Target"
}

function Merge-SettingsFile {
    param(
        [string]$Source,
        [string]$Target,
        [string]$BackupLabel
    )

    $moduleSettings = ConvertFrom-Jsonc -Text (Read-Utf8Text $Source) -Path $Source
    Assert-JsonObject -Value $moduleSettings -Path $Source

    $existingSettings = $null
    if (Test-Path -LiteralPath $Target -PathType Leaf) {
        $existingSettings = ConvertFrom-Jsonc -Text (Read-Utf8Text $Target) -Path $Target
    }

    if ($null -eq $existingSettings) {
        $existingSettings = New-Object System.Management.Automation.PSObject
    }
    Assert-JsonObject -Value $existingSettings -Path $Target

    $changed = $false
    foreach ($moduleProperty in $moduleSettings.PSObject.Properties) {
        $existingProperty = $null
        foreach ($property in $existingSettings.PSObject.Properties) {
            if ($property.Name -ceq $moduleProperty.Name) {
                $existingProperty = $property
                break
            }
        }

        if ($null -eq $existingProperty) {
            $existingSettings | Add-Member -MemberType NoteProperty -Name $moduleProperty.Name -Value $moduleProperty.Value
            $changed = $true
        }
        elseif ((ConvertTo-CanonicalJson $existingProperty.Value) -cne (ConvertTo-CanonicalJson $moduleProperty.Value)) {
            $existingProperty.Value = $moduleProperty.Value
            $changed = $true
        }
    }

    if (-not $changed) {
        Write-Host "Already up to date: $Target"
        return
    }

    if (Test-Path -LiteralPath $Target -PathType Leaf) {
        Backup-TargetFile -Path $Target -Label $BackupLabel
    }

    $json = ConvertTo-Json -InputObject $existingSettings -Depth 100
    Write-Utf8TextAtomic -Path $Target -Content ($json + [Environment]::NewLine)
    Write-Host "Merged settings: $Target"
}

function Merge-KeybindingsFile {
    param(
        [string]$Source,
        [string]$Target,
        [string]$BackupLabel
    )

    $moduleData = ConvertFrom-Jsonc -Text (Read-Utf8Text $Source) -Path $Source
    Assert-JsonArray -Value $moduleData -Path $Source
    $moduleEntries = @($moduleData)

    $existingEntries = @()
    if (Test-Path -LiteralPath $Target -PathType Leaf) {
        $existingData = ConvertFrom-Jsonc -Text (Read-Utf8Text $Target) -Path $Target
        if ($null -ne $existingData) {
            Assert-JsonArray -Value $existingData -Path $Target
            $existingEntries = @($existingData)
        }
    }

    $seen = New-Object 'System.Collections.Generic.HashSet[string]'
    $result = New-Object 'System.Collections.Generic.List[object]'

    foreach ($entry in $existingEntries) {
        [void]$result.Add($entry)
        [void]$seen.Add((ConvertTo-CanonicalJson $entry))
    }

    $added = 0
    foreach ($entry in $moduleEntries) {
        $canonical = ConvertTo-CanonicalJson $entry
        if ($seen.Add($canonical)) {
            [void]$result.Add($entry)
            $added++
        }
    }

    if ($added -eq 0) {
        Write-Host "Already up to date: $Target"
        return
    }

    if (Test-Path -LiteralPath $Target -PathType Leaf) {
        Backup-TargetFile -Path $Target -Label $BackupLabel
    }

    $array = $result.ToArray()
    $json = ConvertTo-Json -InputObject $array -Depth 100
    Write-Utf8TextAtomic -Path $Target -Content ($json + [Environment]::NewLine)
    Write-Host "Merged keybindings: $Target ($added added)"
}

$windowsRoot = Split-Path -Parent $PSScriptRoot
$modulesRoot = Join-Path $windowsRoot 'modules'

$terminalSource = Join-Path $modulesRoot 'windows-terminal\settings.json'
$vscodeSettingsSource = Join-Path $modulesRoot 'vscode\settings.json'
$vscodeKeybindingsSource = Join-Path $modulesRoot 'vscode\keybindings.json'
$keyboardManagerDefaultSource = Join-Path $modulesRoot 'keyboard-manager\default.json'
$keyboardManagerSettingsSource = Join-Path $modulesRoot 'keyboard-manager\settings.json'

$requiredSources = @(
    $terminalSource,
    $vscodeSettingsSource,
    $vscodeKeybindingsSource,
    $keyboardManagerDefaultSource,
    $keyboardManagerSettingsSource
)
foreach ($source in $requiredSources) {
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Missing module file: $source"
    }
}

$terminalSettings = Join-Path $LocalAppData 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
$vscodeUserDir = Join-Path $AppData 'Code\User'
$vscodeSettings = Join-Path $vscodeUserDir 'settings.json'
$vscodeKeybindings = Join-Path $vscodeUserDir 'keybindings.json'
$keyboardManagerDir = Join-Path $LocalAppData 'Microsoft\PowerToys\Keyboard Manager'
$keyboardManagerDefault = Join-Path $keyboardManagerDir 'default.json'
$keyboardManagerSettings = Join-Path $keyboardManagerDir 'settings.json'

# Validate every source before changing any files.
$null = ConvertFrom-Jsonc -Text (Read-Utf8Text $terminalSource) -Path $terminalSource
$parsedVscodeSettings = ConvertFrom-Jsonc -Text (Read-Utf8Text $vscodeSettingsSource) -Path $vscodeSettingsSource
Assert-JsonObject -Value $parsedVscodeSettings -Path $vscodeSettingsSource
$parsedVscodeKeybindings = ConvertFrom-Jsonc -Text (Read-Utf8Text $vscodeKeybindingsSource) -Path $vscodeKeybindingsSource
Assert-JsonArray -Value $parsedVscodeKeybindings -Path $vscodeKeybindingsSource
$null = ConvertFrom-Jsonc -Text (Read-Utf8Text $keyboardManagerDefaultSource) -Path $keyboardManagerDefaultSource
$null = ConvertFrom-Jsonc -Text (Read-Utf8Text $keyboardManagerSettingsSource) -Path $keyboardManagerSettingsSource

$terminalSettingsDir = Split-Path -Parent $terminalSettings
if (-not (Test-Path -LiteralPath $terminalSettingsDir -PathType Container)) {
    throw "Windows Terminal settings directory not found: $terminalSettingsDir"
}

# Validate existing VS Code files before modifying any target.
if (Test-Path -LiteralPath $vscodeSettings -PathType Leaf) {
    $existingVscodeSettings = ConvertFrom-Jsonc -Text (Read-Utf8Text $vscodeSettings) -Path $vscodeSettings
    if ($null -ne $existingVscodeSettings) {
        Assert-JsonObject -Value $existingVscodeSettings -Path $vscodeSettings
    }
}
if (Test-Path -LiteralPath $vscodeKeybindings -PathType Leaf) {
    $existingVscodeKeybindings = ConvertFrom-Jsonc -Text (Read-Utf8Text $vscodeKeybindings) -Path $vscodeKeybindings
    if ($null -ne $existingVscodeKeybindings) {
        Assert-JsonArray -Value $existingVscodeKeybindings -Path $vscodeKeybindings
    }
}

if (-not $SkipProcessCheck) {
    $powerToysProcesses = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'PowerToys*' })
    if ($powerToysProcesses.Count -gt 0) {
        throw 'PowerToys is running. Exit PowerToys before installing Keyboard Manager settings.'
    }
}

if ([string]::IsNullOrWhiteSpace($BackupRoot)) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backupBase = Join-Path $LocalAppData "configs\backups\windows\$stamp"
}
else {
    $backupBase = $BackupRoot
}
$script:BackupRootPath = $backupBase
$suffix = 1
while (Test-Path -LiteralPath $script:BackupRootPath) {
    $script:BackupRootPath = "$backupBase-$suffix"
    $suffix++
}

Install-SnapshotFile -Source $terminalSource -Target $terminalSettings -BackupLabel 'windows-terminal\settings.json'
Merge-SettingsFile -Source $vscodeSettingsSource -Target $vscodeSettings -BackupLabel 'vscode\settings.json'
Merge-KeybindingsFile -Source $vscodeKeybindingsSource -Target $vscodeKeybindings -BackupLabel 'vscode\keybindings.json'
Install-SnapshotFile -Source $keyboardManagerDefaultSource -Target $keyboardManagerDefault -BackupLabel 'keyboard-manager\default.json'
Install-SnapshotFile -Source $keyboardManagerSettingsSource -Target $keyboardManagerSettings -BackupLabel 'keyboard-manager\settings.json'

if ($script:BackupCreated) {
    Write-Host "Backups saved to $($script:BackupRootPath)"
}
else {
    Write-Host 'No backups were needed.'
}
Write-Host 'Restart Windows Terminal, VS Code, and PowerToys to load the updated settings.'
