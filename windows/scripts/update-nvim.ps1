<#
.SYNOPSIS
Fast replace of the installed Windows Neovim/Neovide configuration from this repository.

.DESCRIPTION
Copies the current Windows editor modules into %LOCALAPPDATA%\nvim, updates the
managed init.lua loader, entry point and module order, and backs up the old
configuration first. Existing init.lua code outside the managed loader block and
other files in the Neovim config directory are preserved. Does not install
packages or plugins, and does not change Windows Terminal, PowerToys or VS Code
settings.

.PARAMETER LocalAppData
Override %LOCALAPPDATA%. Intended for testing.

.EXAMPLE
powershell -ExecutionPolicy Bypass -File .\windows\scripts\update-nvim.ps1
#>

[CmdletBinding()]
param(
    [string]$LocalAppData = $env:LOCALAPPDATA
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($LocalAppData)) {
    throw 'LOCALAPPDATA is not set; pass -LocalAppData explicitly.'
}

$script:EditorStartMarker = '-- >>> afchis/configs windows editor >>>'
$script:EditorEndMarker = '-- <<< afchis/configs windows editor <<<'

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

function Get-ManifestValue {
    param(
        [string]$Path,
        [string]$Key
    )

    foreach ($line in [System.IO.File]::ReadAllLines($Path)) {
        if ($line -match ('^\s*' + [regex]::Escape($Key) + '\s*:\s*(.*)$')) {
            return $Matches[1].Trim()
        }
    }
    return $null
}

function ConvertFrom-ManifestList {
    param([string]$Raw)

    if ([string]::IsNullOrWhiteSpace($Raw)) {
        return @()
    }

    $value = $Raw.Trim()
    if ($value.StartsWith('[') -and $value.EndsWith(']')) {
        $value = $value.Substring(1, $value.Length - 2)
    }

    $items = @()
    foreach ($part in ($value -split ',')) {
        $item = $part.Trim().Trim('"').Trim("'")
        if ($item -ne '') {
            $items += $item
        }
    }
    return $items
}

function New-NeovimInitContent {
    param([string]$Existing)

    $startMarker = $script:EditorStartMarker
    $endMarker = $script:EditorEndMarker
    $eol = "`n"
    if ($null -ne $Existing -and $Existing.Contains("`r`n")) {
        $eol = "`r`n"
    }

    $block = $startMarker + $eol + 'require("configs.entry")' + $eol + $endMarker
    if ($null -eq $Existing) {
        return $block + $eol
    }

    $startIndex = $Existing.IndexOf($startMarker, [System.StringComparison]::Ordinal)
    if ($startIndex -ge 0) {
        $endIndex = $Existing.IndexOf($endMarker, $startIndex + $startMarker.Length, [System.StringComparison]::Ordinal)
        if ($endIndex -lt 0) {
            throw 'Managed Neovim loader block has no end marker; fix init.lua before rerunning.'
        }
        $afterEnd = $endIndex + $endMarker.Length
        return $Existing.Substring(0, $startIndex) + $block + $Existing.Substring($afterEnd)
    }

    $prefix = $Existing
    if ($prefix.Length -gt 0) {
        if (-not $prefix.EndsWith("`n")) {
            $prefix += $eol
        }
        $prefix += $eol
    }
    return $prefix + $block + $eol
}

$windowsRoot = Split-Path -Parent $PSScriptRoot
$editorModulesRoot = Join-Path $windowsRoot 'modules\editor'
if (-not (Test-Path -LiteralPath $editorModulesRoot -PathType Container)) {
    throw "Missing editor modules directory: $editorModulesRoot"
}

$editorModuleDirs = @{}
foreach ($directory in @(Get-ChildItem -LiteralPath $editorModulesRoot -Directory)) {
    $manifestPath = Join-Path $directory.FullName 'module.yaml'
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Missing editor module manifest: $manifestPath"
    }
    $moduleId = Get-ManifestValue -Path $manifestPath -Key 'id'
    if ([string]::IsNullOrWhiteSpace($moduleId)) {
        throw "Missing 'id' in editor module manifest: $manifestPath"
    }
    if ($editorModuleDirs.ContainsKey($moduleId)) {
        throw "Duplicate editor module id '$moduleId': $manifestPath"
    }
    $editorModuleDirs[$moduleId] = [pscustomobject]@{
        Id = $moduleId
        Directory = $directory.FullName
        Requires = @(ConvertFrom-ManifestList -Raw (Get-ManifestValue -Path $manifestPath -Key 'requires'))
    }
}

$resolvedEditorModules = New-Object 'System.Collections.Generic.List[string]'
$visitingEditorModules = New-Object 'System.Collections.Generic.HashSet[string]'
$visitedEditorModules = New-Object 'System.Collections.Generic.HashSet[string]'

function Resolve-EditorModule {
    param([string]$ModuleId)

    if ($visitedEditorModules.Contains($ModuleId)) {
        return
    }
    if (-not $editorModuleDirs.ContainsKey($ModuleId)) {
        throw "Unknown editor module dependency: $ModuleId"
    }
    if (-not $visitingEditorModules.Add($ModuleId)) {
        throw "Cyclic editor module dependency involving: $ModuleId"
    }
    foreach ($dependency in $editorModuleDirs[$ModuleId].Requires) {
        Resolve-EditorModule -ModuleId $dependency
    }
    [void]$visitingEditorModules.Remove($ModuleId)
    [void]$visitedEditorModules.Add($ModuleId)
    [void]$resolvedEditorModules.Add($ModuleId)
}

foreach ($moduleId in ($editorModuleDirs.Keys | Sort-Object)) {
    Resolve-EditorModule -ModuleId $moduleId
}
if (-not $editorModuleDirs.ContainsKey('core-nvim')) {
    throw 'Missing required editor module: core-nvim'
}

$nvimEntrySource = Join-Path $editorModuleDirs['core-nvim'].Directory 'init.lua'
if (-not (Test-Path -LiteralPath $nvimEntrySource -PathType Leaf)) {
    throw "Missing Neovim entry source: $nvimEntrySource"
}

$nvimConfigDir = Join-Path $LocalAppData 'nvim'
$nvimDataDir = Join-Path $LocalAppData 'nvim-data'
$nvimInitFile = Join-Path $nvimConfigDir 'init.lua'
$nvimInitVim = Join-Path $nvimConfigDir 'init.vim'
$nvimEntryFile = Join-Path $nvimConfigDir 'lua\configs\entry.lua'
$nvimLuaModulesDir = Join-Path $nvimConfigDir 'lua\modules'
$nvimStateFile = Join-Path $nvimDataDir 'configs\modules'

if (Test-Path -LiteralPath $nvimInitVim -PathType Leaf) {
    throw "Neovim init.vim found at $nvimInitVim. Move or merge it before updating Windows editor modules."
}

$existingInit = $null
if (Test-Path -LiteralPath $nvimInitFile -PathType Leaf) {
    $existingInit = Read-Utf8Text $nvimInitFile
    $startCount = [regex]::Matches($existingInit, [regex]::Escape($script:EditorStartMarker)).Count
    $endCount = [regex]::Matches($existingInit, [regex]::Escape($script:EditorEndMarker)).Count
    if ($startCount -eq 1 -and $endCount -eq 1) {
        $startPosition = $existingInit.IndexOf($script:EditorStartMarker, [System.StringComparison]::Ordinal)
        $endPosition = $existingInit.IndexOf($script:EditorEndMarker, [System.StringComparison]::Ordinal)
        if ($endPosition -le $startPosition) {
            throw "Managed Neovim loader block in $nvimInitFile is out of order; fix it before rerunning."
        }
    }
    elseif ($startCount -ne 0 -or $endCount -ne 0) {
        throw "Managed Neovim loader block markers in $nvimInitFile are inconsistent; fix them before rerunning."
    }
}
$newInitContent = New-NeovimInitContent -Existing $existingInit

$stageRoot = Join-Path $LocalAppData ('.configs-nvim-update-' + [Guid]::NewGuid().ToString('N'))
$backupRoot = $null

try {
    $stageModules = Join-Path $stageRoot 'lua\modules'
    foreach ($moduleId in $resolvedEditorModules) {
        $sourceDir = $editorModuleDirs[$moduleId].Directory
        $moduleTargetDir = Join-Path $stageModules $moduleId
        New-Item -ItemType Directory -Path $moduleTargetDir -Force | Out-Null
        $luaFiles = @(Get-ChildItem -LiteralPath $sourceDir -File -Filter '*.lua' | Sort-Object Name)
        if ($luaFiles.Count -eq 0) {
            throw "Editor module '$moduleId' has no Lua files: $sourceDir"
        }
        foreach ($file in $luaFiles) {
            Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $moduleTargetDir $file.Name) -Force
        }
    }

    $stageEntryFile = Join-Path $stageRoot 'lua\configs\entry.lua'
    $stageEntryDir = Split-Path -Parent $stageEntryFile
    New-Item -ItemType Directory -Path $stageEntryDir -Force | Out-Null
    Copy-Item -LiteralPath $nvimEntrySource -Destination $stageEntryFile -Force

    $stateContent = (($resolvedEditorModules -join "`n") + "`n")
    $stateDirectory = Split-Path -Parent $nvimStateFile
    New-Item -ItemType Directory -Path $stateDirectory -Force | Out-Null

    $configExists = Test-Path -LiteralPath $nvimConfigDir
    $stateExists = Test-Path -LiteralPath $nvimStateFile -PathType Leaf
    if ($configExists -or $stateExists) {
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $backupBase = Join-Path $LocalAppData "configs\backups\windows\$stamp"
        $backupRoot = $backupBase
        $suffix = 1
        while (Test-Path -LiteralPath $backupRoot) {
            $backupRoot = "$backupBase-$suffix"
            $suffix++
        }
        New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
        if ($configExists) {
            $backupConfig = Join-Path $backupRoot 'nvim'
            Copy-Item -LiteralPath $nvimConfigDir -Destination $backupConfig -Recurse -Force
        }
        if ($stateExists) {
            $backupState = Join-Path $backupRoot 'nvim-data\configs\modules'
            $backupStateDir = Split-Path -Parent $backupState
            New-Item -ItemType Directory -Path $backupStateDir -Force | Out-Null
            Copy-Item -LiteralPath $nvimStateFile -Destination $backupState -Force
        }
    }

    New-Item -ItemType Directory -Path $nvimConfigDir -Force | Out-Null
    $nvimLuaDir = Split-Path -Parent $nvimLuaModulesDir
    New-Item -ItemType Directory -Path $nvimLuaDir -Force | Out-Null
    if (Test-Path -LiteralPath $nvimLuaModulesDir) {
        Remove-Item -LiteralPath $nvimLuaModulesDir -Recurse -Force
    }
    Move-Item -LiteralPath $stageModules -Destination $nvimLuaModulesDir

    $nvimEntryDir = Split-Path -Parent $nvimEntryFile
    New-Item -ItemType Directory -Path $nvimEntryDir -Force | Out-Null
    Copy-Item -LiteralPath $stageEntryFile -Destination $nvimEntryFile -Force
    Write-Utf8TextAtomic -Path $nvimInitFile -Content $newInitContent

    $existingState = $null
    if (Test-Path -LiteralPath $nvimStateFile -PathType Leaf) {
        $existingState = Read-Utf8Text $nvimStateFile
    }
    if ($null -eq $existingState -or $existingState -cne $stateContent) {
        Write-Utf8TextAtomic -Path $nvimStateFile -Content $stateContent
    }

    Write-Host "Installed Neovim modules: $($resolvedEditorModules -join ', ')"
    Write-Host "Installed config: $nvimConfigDir"
    if ($null -ne $backupRoot) {
        Write-Host "Backup: $backupRoot"
    }
    Write-Host 'Restart Neovim and Neovide to load the updated configuration.'
}
finally {
    if (Test-Path -LiteralPath $stageRoot) {
        Remove-Item -LiteralPath $stageRoot -Recurse -Force
    }
}
