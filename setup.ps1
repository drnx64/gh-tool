<#
.SYNOPSIS
Installs gh-tool and sets up GitHub accounts, the agent skill, and the g launcher.

.DESCRIPTION
Interactive setup script for gh-tool. It can run standalone (downloads the repo)
or from inside an existing gh-tool checkout. It asks where to install, copies
the files there, updates SKILL.md with the installed path, optionally installs
the skill for AI coding agents, adds GitHub accounts using gh-tool's own
commands, and can install the g launcher and run the health check.

.PARAMETER InstallRoot
Non-interactive install location. If the path does not end in gh-tool, the
folder gh-tool is created inside it.

.PARAMETER Yes
Accept the default answer for confirmation prompts. Token input is still
required when account setup is not skipped.

.PARAMETER SkipAccounts
Do not ask for GitHub accounts.

.PARAMETER SkipSkill
Do not install SKILL.md for AI coding agents.

.PARAMETER SkipLauncherPrompt
Do not offer to install the g launcher.

.PARAMETER SkipHealthCheck
Do not run the dr health check at the end.

.PARAMETER Update
Replace the tool files in an existing install with the latest copy from GitHub.
Accounts, settings and undo history are kept, and SKILL.md is re-patched.

.PARAMETER Uninstall
Remove the tool files, the g launcher block, and installed agent skill copies.
Accounts, settings and undo history are kept unless -RemoveData is also given.

.PARAMETER RemoveData
With -Uninstall, also delete gh-accounts.json, gh-accounts.backup.json,
gh-tool.state.json and gh-tool.journal.json.
#>
[CmdletBinding()]
param(
    [string]$InstallRoot = '',
    [switch]$Yes,
    [switch]$SkipAccounts,
    [switch]$SkipSkill,
    [switch]$SkipLauncherPrompt,
    [switch]$SkipHealthCheck,
    [switch]$Update,
    [switch]$Uninstall,
    [switch]$RemoveData
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}
catch { }

$RepoUrl = 'https://github.com/drnx64/gh-tool.git'
$RepoZipUrl = 'https://github.com/drnx64/gh-tool/archive/refs/heads/main.zip'
$OldSkillScriptPath = 'C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1'
$OldSkillRootPath = 'C:\Users\ADMIN\Projects\.opencode\gh-tool'
$DataFileNames = @('gh-accounts.json', 'gh-accounts.backup.json', 'gh-tool.state.json', 'gh-tool.journal.json', 'gh-tool.cache.json')
$ProfileBlockStart = '# >>> gh-tool launcher (managed by gh-tool.ps1 ins) >>>'
$ProfileBlockEnd = '# <<< gh-tool launcher <<<'
$tempRoot = ''
$destination = ''
$installedSkillPaths = @()
$preservedDataDir = ''

function Test-IsWindowsPlatform {
    return ([System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT)
}

$scriptPath = ''
try {
    $commandPathProperty = $MyInvocation.MyCommand.PSObject.Properties['Path']
    if ($null -ne $commandPathProperty -and $commandPathProperty.Value) {
        $scriptPath = [string]$commandPathProperty.Value
    }
}
catch { }
if (-not $scriptPath) {
    $psCommandPathVar = Get-Variable -Name 'PSCommandPath' -ValueOnly -ErrorAction SilentlyContinue
    if ($psCommandPathVar) { $scriptPath = [string]$psCommandPathVar }
}

# ---------------------------------------------------------------------------
# Output helpers (ASCII only so Windows PowerShell consoles stay readable)
# ---------------------------------------------------------------------------
function Write-Phase {
    param([int]$Number, [string]$Title)
    Write-Host ''
    Write-Host ('=' * 64) -ForegroundColor DarkGray
    Write-Host ("Phase {0} - {1}" -f $Number, $Title) -ForegroundColor Cyan
    Write-Host ('=' * 64) -ForegroundColor DarkGray
}

function Write-Step {
    param([string]$Text)
    Write-Host ('  -> ' + $Text) -ForegroundColor Cyan
}

function Write-Info {
    param([string]$Text)
    Write-Host ('  ' + $Text) -ForegroundColor Gray
}

function Write-Ok {
    param([string]$Text)
    Write-Host ('  [ok] ' + $Text) -ForegroundColor Green
}

function Write-Warn {
    param([string]$Text)
    Write-Host ('  [warn] ' + $Text) -ForegroundColor Yellow
}

function Write-Fail {
    param([string]$Text)
    Write-Host ('  [error] ' + $Text) -ForegroundColor Red
}

# ---------------------------------------------------------------------------
# Input helpers
# ---------------------------------------------------------------------------
function Read-YesNo {
    param([string]$Prompt, [bool]$DefaultYes = $false)
    $suffix = if ($DefaultYes) { '[Y/n]' } else { '[y/N]' }
    while ($true) {
        $raw = Read-Host ("{0} {1}" -f $Prompt, $suffix)
        $answer = ([string]$raw).Trim().ToLowerInvariant()
        if (-not $answer) { return $DefaultYes }
        if ($answer -match '^(y|ye|yes|yeah|yep|yup|ya|ok|okay|sure|true|1)$') { return $true }
        if ($answer -match '^(n|no|nah|nope|nay|never|false|0)$') { return $false }
        Write-Warn 'Please answer yes or no.'
    }
}

function Read-MenuChoice {
    param([string]$Prompt, [int]$Min, [int]$Max, [int]$Default)
    while ($true) {
        $raw = Read-Host $Prompt
        $text = ([string]$raw).Trim()
        if (-not $text -and $Default -ge $Min -and $Default -le $Max) { return $Default }
        $number = 0
        if ([int]::TryParse($text, [ref]$number) -and $number -ge $Min -and $number -le $Max) { return $number }
        Write-Warn ("Enter a number from {0} to {1}." -f $Min, $Max)
    }
}

function Read-GitHubUsername {
    while ($true) {
        $raw = Read-Host 'GitHub username (used as the account id)'
        $name = ([string]$raw).Trim().TrimStart('@')
        if (-not $name) {
            Write-Warn 'Please enter a GitHub username.'
            continue
        }
        if ($name -notmatch '^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$') {
            Write-Warn 'Use letters, digits, and dashes only (1-39 characters).'
            continue
        }
        return $name
    }
}

function Read-SkillSelection {
    param([int]$Count, [int]$DefaultChoice)
    while ($true) {
        $raw = Read-Host ("Install to which? comma-separated numbers, or 'all' (default {0})" -f $DefaultChoice)
        $text = ([string]$raw).Trim().ToLowerInvariant()
        if (-not $text) { return @($DefaultChoice) }
        if ($text -eq 'all') { return @(1..$Count) }
        if ($text -match '^(none|0|skip|n|no)$') { return @() }
        $selected = @()
        $valid = $true
        foreach ($part in ($text -split ',')) {
            $piece = $part.Trim()
            if (-not $piece) { continue }
            $number = 0
            if (-not [int]::TryParse($piece, [ref]$number) -or $number -lt 1 -or $number -gt $Count) {
                $valid = $false
                break
            }
            if ($selected -notcontains $number) { $selected += $number }
        }
        if ($valid -and $selected.Count -gt 0) { return $selected }
        Write-Warn 'Enter valid numbers separated by commas, all, or none.'
    }
}

function Cancel-Setup {
    throw (New-Object System.OperationCanceledException 'cancelled')
}

# ---------------------------------------------------------------------------
# File and JSON helpers
# ---------------------------------------------------------------------------
function Get-ObjectValue {
    param($Object, [string]$Name, $Default = '')
    if ($null -eq $Object) { return $Default }
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) { return $Default }
    return $property.Value
}

function Get-UserHomePath {
    $homePath = [Environment]::GetFolderPath('UserProfile')
    if (-not $homePath) { $homePath = $HOME }
    return [string]$homePath
}

function Copy-ToolFilesRecursive {
    param([string]$Source, [string]$Destination)
    if (-not (Test-Path -LiteralPath $Destination -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $Destination -Force
    }
    foreach ($item in @(Get-ChildItem -LiteralPath $Source -Force)) {
        if ($item.Name -eq '.git') { continue }
        $target = Join-Path $Destination $item.Name
        if ($item.PSIsContainer) {
            Copy-ToolFilesRecursive -Source $item.FullName -Destination $target
        }
        else {
            if ($DataFileNames -contains $item.Name) { continue }
            Copy-Item -LiteralPath $item.FullName -Destination $target -Force
        }
    }
}

function Copy-InstallFolder {
    param([string]$Source, [string]$Destination)
    $parent = Split-Path -Parent $Destination
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        $null = New-Item -ItemType Directory -Path $parent -Force
    }
    $null = New-Item -ItemType Directory -Path $Destination -Force
    Copy-ToolFilesRecursive -Source $Source -Destination $Destination
}

function Move-InstallFolder {
    param([string]$Source, [string]$Destination)
    $parent = Split-Path -Parent $Destination
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        $null = New-Item -ItemType Directory -Path $parent -Force
    }
    try {
        Set-Location -LiteralPath ([System.IO.Path]::GetTempPath())
        Move-Item -LiteralPath $Source -Destination $Destination -ErrorAction Stop
    }
    catch {
        if (Test-Path -LiteralPath $Destination) {
            Remove-Item -LiteralPath $Destination -Recurse -Force -ErrorAction SilentlyContinue
        }
        Copy-InstallFolder -Source $Source -Destination $Destination
        Write-Warn 'The folder was copied instead of moved.'
    }
}

function Get-AccountsInfo {
    param([string]$ToolDir)
    $path = Join-Path $ToolDir 'gh-accounts.json'
    $result = @{ Path = $path; Ids = @(); Default = '' }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $result }
    try {
        $data = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
        $ids = @()
        foreach ($account in @(Get-ObjectValue -Object $data -Name 'accounts' -Default @())) {
            if ($null -eq $account) { continue }
            $id = [string](Get-ObjectValue -Object $account -Name 'id' -Default '')
            if ($id) { $ids += $id }
        }
        $result.Ids = $ids
        $result.Default = [string](Get-ObjectValue -Object $data -Name 'default' -Default '')
    }
    catch { }
    return $result
}

function Set-LauncherOffered {
    # Prevent gh-tool's first-run launcher prompt while setup is driving the
    # account commands. Phase 3 asks about the launcher explicitly.
    param([string]$ToolDir)
    $statePath = Join-Path $ToolDir 'gh-tool.state.json'
    $document = [ordered]@{
        version       = 1
        pins          = @{}
        settings      = @{ launcherOffered = 'yes' }
        branchCache   = @{}
        trustedChecks = @{}
    }
    if (Test-Path -LiteralPath $statePath -PathType Leaf) {
        try {
            $existing = [System.IO.File]::ReadAllText($statePath) | ConvertFrom-Json
            $version = Get-ObjectValue -Object $existing -Name 'version' -Default 1
            if ($version) { $document['version'] = $version }
            foreach ($section in @('pins', 'settings', 'branchCache', 'trustedChecks')) {
                $value = Get-ObjectValue -Object $existing -Name $section -Default $null
                if ($null -ne $value) {
                    $table = @{}
                    foreach ($property in $value.PSObject.Properties) { $table[$property.Name] = $property.Value }
                    $document[$section] = $table
                }
            }
        }
        catch { }
    }
    $document['settings']['launcherOffered'] = 'yes'
    [System.IO.File]::WriteAllText($statePath, (($document | ConvertTo-Json -Depth 6) + [Environment]::NewLine), [System.Text.UTF8Encoding]::new($false))
}

function Invoke-ToolCommand {
    param([string]$ToolPath, [string[]]$ToolArgs)
    & $ToolPath @ToolArgs
    return $LASTEXITCODE
}

# ---------------------------------------------------------------------------
# Update and uninstall helpers
# ---------------------------------------------------------------------------
function Get-RepoFolderFromGitHub {
    param([string]$TempRoot)
    $override = [string]$env:GH_TOOL_SETUP_SOURCE_DIR
    if ($override -and (Test-Path -LiteralPath $override -PathType Container)) {
        return $override
    }

    $cloneDir = Join-Path $TempRoot 'gh-tool'
    $downloaded = $false
    if (Get-Command git -ErrorAction SilentlyContinue) {
        Write-Step ("Downloading the repo ({0})..." -f $RepoUrl)
        try {
            & git clone --depth 1 --quiet $RepoUrl $cloneDir 2>$null
            if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath (Join-Path $cloneDir 'gh-tool.ps1') -PathType Leaf)) {
                $downloaded = $true
            }
            else {
                Write-Warn 'git clone did not finish; trying the zip download instead.'
            }
        }
        catch {
            Write-Warn 'git clone failed; trying the zip download instead.'
        }
    }

    if (-not $downloaded) {
        $zipPath = Join-Path $TempRoot 'gh-tool.zip'
        Write-Step ("Downloading the repo ({0})..." -f $RepoZipUrl)
        Invoke-WebRequest -Uri $RepoZipUrl -OutFile $zipPath -UseBasicParsing
        Write-Step 'Extracting the zip file...'
        Expand-Archive -LiteralPath $zipPath -DestinationPath $TempRoot -Force
        $extracted = Get-ChildItem -LiteralPath $TempRoot -Directory | Where-Object {
            Test-Path -LiteralPath (Join-Path $_.FullName 'gh-tool.ps1') -PathType Leaf
        } | Select-Object -First 1
        if ($null -eq $extracted) {
            throw 'The downloaded zip did not contain gh-tool.ps1.'
        }
        if ($extracted.FullName -ne $cloneDir) {
            Write-Step 'Renaming folder...'
            if (Test-Path -LiteralPath $cloneDir) { Remove-Item -LiteralPath $cloneDir -Recurse -Force }
            Rename-Item -LiteralPath $extracted.FullName -NewName 'gh-tool'
        }
        Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
    }

    if (-not (Test-Path -LiteralPath (Join-Path $cloneDir 'gh-tool.ps1') -PathType Leaf)) {
        throw 'The downloaded repo does not contain gh-tool.ps1.'
    }
    return $cloneDir
}

function Get-SkillTargets {
    $userHome = Get-UserHomePath
    $override = [string]$env:GH_TOOL_SKILL_HOME
    if ($override) { $userHome = $override }
    $definitions = @(
        @{ Name = 'OpenCode'; Parts = @('.opencode', 'skills', 'gh-tool', 'SKILL.md') },
        @{ Name = 'Claude Code'; Parts = @('.claude', 'skills', 'gh-tool', 'SKILL.md') },
        @{ Name = 'Codex'; Parts = @('.codex', 'skills', 'gh-tool', 'SKILL.md') }
    )
    $targets = @()
    foreach ($definition in $definitions) {
        $path = $userHome
        foreach ($part in $definition.Parts) { $path = Join-Path $path $part }
        $detectPath = Join-Path $userHome $definition.Parts[0]
        $targets += [pscustomobject]@{
            Name     = $definition.Name
            Path     = $path
            Detected = (Test-Path -LiteralPath $detectPath -PathType Container)
        }
    }
    return $targets
}

function Update-SkillReferences {
    param([string]$ToolDir)
    $skillFile = Join-Path $ToolDir 'SKILL.md'
    if (-not (Test-Path -LiteralPath $skillFile -PathType Leaf)) {
        Write-Warn 'SKILL.md was not found in the install folder.'
        return
    }
    $newRootPath = $ToolDir
    $newScriptPath = Join-Path $ToolDir 'gh-tool.ps1'
    $skillContent = [System.IO.File]::ReadAllText($skillFile)
    $updatedContent = $skillContent.Replace($OldSkillScriptPath, $newScriptPath).Replace($OldSkillRootPath, $newRootPath)
    $escapedOldScript = $OldSkillScriptPath.Replace('\', '\\')
    $escapedOldRoot = $OldSkillRootPath.Replace('\', '\\')
    $updatedContent = $updatedContent.Replace($escapedOldScript, $newScriptPath.Replace('\', '\\')).Replace($escapedOldRoot, $newRootPath.Replace('\', '\\'))
    if ($updatedContent -ne $skillContent) {
        Write-Step 'Updating SKILL.md path references...'
        [System.IO.File]::WriteAllText($skillFile, $updatedContent, [System.Text.UTF8Encoding]::new($false))
        Write-Ok ("SKILL.md now points to {0}" -f $newScriptPath)
    }
    elseif ($skillContent.Contains($newScriptPath)) {
        Write-Ok 'SKILL.md already points to this install.'
    }
    else {
        Write-Warn ("Could not find the old path in SKILL.md; update it manually to {0}" -f $newScriptPath)
    }

    $patchedContent = if ($updatedContent -ne $skillContent) { $updatedContent } else { $skillContent }
    foreach ($target in @(Get-SkillTargets)) {
        if (-not (Test-Path -LiteralPath $target.Path -PathType Leaf)) { continue }
        $existing = [System.IO.File]::ReadAllText($target.Path)
        if ($existing -ne $patchedContent) {
            [System.IO.File]::WriteAllText($target.Path, $patchedContent, [System.Text.UTF8Encoding]::new($false))
            Write-Ok ("Refreshed {0} skill: {1}" -f $target.Name, $target.Path)
        }
    }
}

function Remove-LauncherFromProfiles {
    $profiles = @()
    $override = [string]$env:GH_TOOL_PROFILE_FILES
    if ($override) {
        $separator = [string][System.IO.Path]::PathSeparator
        $profiles = @($override -split [regex]::Escape($separator) | Where-Object { $_ })
    }
    else {
        if ($PROFILE) {
            try { $profiles += [string]$PROFILE.CurrentUserAllHosts } catch { }
        }
        $documents = [Environment]::GetFolderPath('MyDocuments')
        if (-not $documents) { $documents = Join-Path (Get-UserHomePath) 'Documents' }
        if (Test-IsWindowsPlatform) {
            $profiles += (Join-Path (Join-Path $documents 'WindowsPowerShell') 'profile.ps1')
        }
        $profiles += (Join-Path (Join-Path $documents 'PowerShell') 'profile.ps1')
    }

    $removed = @()
    $seen = @{}
    $pattern = '(?s)\r?\n?' + [regex]::Escape($ProfileBlockStart) + '.*?' + [regex]::Escape($ProfileBlockEnd) + '\r?\n?'
    foreach ($path in $profiles) {
        if (-not $path) { continue }
        $fullPath = [System.IO.Path]::GetFullPath($path)
        if ($seen.ContainsKey($fullPath)) { continue }
        $seen[$fullPath] = $true
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { continue }
        $text = [System.IO.File]::ReadAllText($fullPath)
        if (-not $text.Contains($ProfileBlockStart)) { continue }
        $cleaned = ([regex]::Replace($text, $pattern, "`n")).TrimEnd()
        [System.IO.File]::WriteAllText($fullPath, $cleaned + "`n", [System.Text.UTF8Encoding]::new($true))
        $removed += $fullPath
    }
    return $removed
}

function Remove-InstalledSkillCopies {
    $removed = @()
    foreach ($target in @(Get-SkillTargets)) {
        $path = $target.Path
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        Remove-Item -LiteralPath $path -Force
        $skillDir = Split-Path -Parent $path
        if ((Test-Path -LiteralPath $skillDir -PathType Container) -and -not (Get-ChildItem -LiteralPath $skillDir -Force)) {
            Remove-Item -LiteralPath $skillDir -Force
        }
        $removed += $path
    }
    return $removed
}

function Resolve-ManagedToolFolder {
    param([string]$Root, [string]$ScriptDir)
    if ($Root) {
        $rawRoot = $Root.Trim()
        if (-not [System.IO.Path]::IsPathRooted($rawRoot)) {
            $rawRoot = Join-Path (Get-Location).Path $rawRoot
        }
        if ((Split-Path -Leaf $rawRoot) -ne 'gh-tool') {
            return [System.IO.Path]::GetFullPath((Join-Path $rawRoot 'gh-tool'))
        }
        return [System.IO.Path]::GetFullPath($rawRoot)
    }
    if ($ScriptDir -and
        (Test-Path -LiteralPath (Join-Path $ScriptDir 'gh-tool.ps1') -PathType Leaf) -and
        -not (Test-Path -LiteralPath (Join-Path $ScriptDir '.git') -PathType Container)) {
        return [System.IO.Path]::GetFullPath($ScriptDir)
    }
    return [System.IO.Path]::GetFullPath((Join-Path (Get-UserHomePath) 'gh-tool'))
}

function Invoke-SetupUpdate {
    param([string]$InstallRoot, [string]$ScriptDir, [bool]$Yes, [bool]$SkipHealthCheck, [ref]$TempRoot)
    Write-Phase 1 'Update gh-tool'
    $target = Resolve-ManagedToolFolder -Root $InstallRoot -ScriptDir $ScriptDir
    Write-Info ("Install folder: {0}" -f $target)
    if (-not (Test-Path -LiteralPath (Join-Path $target 'gh-tool.ps1') -PathType Leaf)) {
        throw ("gh-tool is not installed at {0}. Run setup without -Update first." -f $target)
    }
    if (-not $Yes) {
        if (-not (Read-YesNo -Prompt 'Replace the tool files in this folder? Accounts, settings and undo history are kept.' -DefaultYes $true)) {
            Cancel-Setup
        }
    }

    $temp = Join-Path ([System.IO.Path]::GetTempPath()) ('gh-tool-setup-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    $TempRoot.Value = $temp
    $null = New-Item -ItemType Directory -Path $temp -Force
    $source = Get-RepoFolderFromGitHub -TempRoot $temp
    Write-Step ("Copying the downloaded files to {0}..." -f $target)
    Copy-ToolFilesRecursive -Source $source -Destination $target
    Update-SkillReferences -ToolDir $target
    Write-Ok 'gh-tool updated. The new version takes effect on the next run.'

    if (-not $SkipHealthCheck) {
        Write-Step 'Running the health check (dr)...'
        $toolPath = Join-Path $target 'gh-tool.ps1'
        $previousLocation = Get-Location
        try {
            Set-Location -LiteralPath $target
            $code = Invoke-ToolCommand -ToolPath $toolPath -ToolArgs @('dr')
        }
        finally {
            Set-Location -LiteralPath $previousLocation
        }
        if ($code -eq 0) { Write-Ok 'Health check passed.' }
        else { Write-Warn ("Health check reported issues. Rerun it with: & '{0}' dr" -f $toolPath) }
    }

    Write-Host ''
    Write-Host 'Update complete.' -ForegroundColor Green
    Write-Host ("  Install folder : {0}" -f $target)
}

function Invoke-SetupUninstall {
    param([string]$InstallRoot, [string]$ScriptDir, [bool]$Yes, [bool]$RemoveData)
    Write-Phase 1 'Uninstall gh-tool'
    $target = Resolve-ManagedToolFolder -Root $InstallRoot -ScriptDir $ScriptDir
    Write-Info ("Install folder: {0}" -f $target)
    if (-not (Test-Path -LiteralPath $target -PathType Container)) {
        throw ("No gh-tool folder was found at {0}." -f $target)
    }
    $hasTool = Test-Path -LiteralPath (Join-Path $target 'gh-tool.ps1') -PathType Leaf
    $hasData = @($DataFileNames | Where-Object { Test-Path -LiteralPath (Join-Path $target $_) -PathType Leaf }).Count -gt 0
    if (-not $hasTool -and -not ($RemoveData -and $hasData)) {
        throw ("gh-tool was not found at {0}." -f $target)
    }
    if ($RemoveData) {
        Write-Info 'Accounts, settings and undo history will also be deleted.'
    }
    else {
        Write-Info 'Accounts, settings and undo history are kept.'
    }
    if (-not $Yes) {
        if (-not (Read-YesNo -Prompt ("Uninstall gh-tool from {0}?" -f $target) -DefaultYes $false)) {
            Cancel-Setup
        }
    }

    $removedProfiles = @(Remove-LauncherFromProfiles)
    foreach ($profilePath in $removedProfiles) {
        Write-Ok ("Removed the g launcher from {0}" -f $profilePath)
    }
    $removedSkills = @(Remove-InstalledSkillCopies)
    foreach ($skillPath in $removedSkills) {
        Write-Ok ("Removed skill file {0}" -f $skillPath)
    }

    $skipped = @()
    $previousLocation = Get-Location
    try {
        Set-Location -LiteralPath ([System.IO.Path]::GetTempPath())
        foreach ($item in @(Get-ChildItem -LiteralPath $target -Force)) {
            if ($item.Name -eq '.git') { $skipped += $item.Name; continue }
            if (-not $RemoveData -and ($DataFileNames -contains $item.Name)) { $skipped += $item.Name; continue }
            Remove-Item -LiteralPath $item.FullName -Recurse -Force
        }
        if ($skipped.Count -eq 0 -and (Test-Path -LiteralPath $target)) {
            if (-not (Get-ChildItem -LiteralPath $target -Force)) {
                Remove-Item -LiteralPath $target -Force
            }
        }
    }
    finally {
        Set-Location -LiteralPath $previousLocation
    }

    Write-Host ''
    Write-Host 'Uninstall complete.' -ForegroundColor Green
    Write-Host ("  Removed from   : {0}" -f $target)
    if ($skipped.Count -gt 0) {
        Write-Info ("Kept: {0}" -f ($skipped -join ', '))
        Write-Host ("  Remaining files stay in {0}" -f $target) -ForegroundColor Gray
    }
}

# ---------------------------------------------------------------------------
# Main setup
# ---------------------------------------------------------------------------
$exitCode = 0
try {
    if ($Update -or $Uninstall) {
        if ($Update -and $Uninstall) { throw 'Use either -Update or -Uninstall, not both.' }
        $managedScriptDir = ''
        if ($scriptPath) { $managedScriptDir = Split-Path -Parent $scriptPath }
        if ($Update) {
            Invoke-SetupUpdate -InstallRoot $InstallRoot -ScriptDir $managedScriptDir -Yes ([bool]$Yes) -SkipHealthCheck ([bool]$SkipHealthCheck) -TempRoot ([ref]$tempRoot)
        }
        else {
            Invoke-SetupUninstall -InstallRoot $InstallRoot -ScriptDir $managedScriptDir -Yes ([bool]$Yes) -RemoveData ([bool]$RemoveData)
        }
    }
    else {
    Write-Host ''
    Write-Host 'gh-tool setup' -ForegroundColor Cyan
    Write-Host 'This will install gh-tool and help you configure GitHub accounts.' -ForegroundColor Gray

    # -----------------------------------------------------------------------
    # Phase 1: install location + files + skill
    # -----------------------------------------------------------------------
    Write-Phase 1 'Install gh-tool'

    $userHome = Get-UserHomePath
    $documents = [Environment]::GetFolderPath('MyDocuments')
    if (-not $documents) { $documents = Join-Path $userHome 'Documents' }
    $downloads = Join-Path $userHome 'Downloads'

    if ($InstallRoot) {
        $rawRoot = $InstallRoot.Trim()
        if (-not [System.IO.Path]::IsPathRooted($rawRoot)) {
            $rawRoot = Join-Path (Get-Location).Path $rawRoot
        }
        if ((Split-Path -Leaf $rawRoot) -ne 'gh-tool') {
            $destination = Join-Path $rawRoot 'gh-tool'
        }
        else {
            $destination = $rawRoot
        }
        $destination = [System.IO.Path]::GetFullPath($destination)
    }
    else {
        Write-Info "Choose where to keep gh-tool. A folder named 'gh-tool' will be created inside it."
        Write-Host ''
        Write-Host ("  [1] User folder    {0}" -f (Join-Path $userHome 'gh-tool'))
        Write-Host ("  [2] Documents      {0}" -f (Join-Path $documents 'gh-tool'))
        Write-Host ("  [3] Downloads      {0}" -f (Join-Path $downloads 'gh-tool'))
        Write-Host '  [4] Custom path'
        Write-Host ''
        $locationChoice = Read-MenuChoice -Prompt 'Select [1-4]' -Min 1 -Max 4 -Default 1
        $rootPath = ''
        if ($locationChoice -eq 1) { $rootPath = $userHome }
        elseif ($locationChoice -eq 2) { $rootPath = $documents }
        elseif ($locationChoice -eq 3) { $rootPath = $downloads }
        else {
            while ($true) {
                $rawCustom = Read-Host 'Enter a folder path (the gh-tool folder will be created inside it)'
                $custom = ([string]$rawCustom).Trim().Trim('"').Trim("'")
                if (-not $custom) {
                    Write-Warn 'Please enter a folder path.'
                    continue
                }
                $custom = [Environment]::ExpandEnvironmentVariables($custom)
                if (-not [System.IO.Path]::IsPathRooted($custom)) {
                    $custom = Join-Path (Get-Location).Path $custom
                }
                if ((Split-Path -Leaf $custom) -eq 'gh-tool') {
                    $rootPath = Split-Path -Parent $custom
                    if (-not $rootPath) { $rootPath = $custom }
                }
                else {
                    $rootPath = $custom
                }
                break
            }
        }
        if ((Split-Path -Leaf $rootPath) -eq 'gh-tool') {
            $destination = [System.IO.Path]::GetFullPath($rootPath)
        }
        else {
            $destination = [System.IO.Path]::GetFullPath((Join-Path $rootPath 'gh-tool'))
        }
    }

    Write-Host ''
    Write-Info ("Install folder: {0}" -f $destination)
    Write-Warn 'This folder will be the default location all project skills refer to.'
    if (-not $Yes) {
        if (-not (Read-YesNo -Prompt 'Proceed with this location?' -DefaultYes $true)) {
            Cancel-Setup
        }
    }

    $scriptDir = ''
    if ($scriptPath) { $scriptDir = Split-Path -Parent $scriptPath }
    $isInRepo = $false
    if ($scriptDir -and
        (Test-Path -LiteralPath (Join-Path $scriptDir 'gh-tool.ps1') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $scriptDir 'gh-tool') -PathType Container) -and
        (Test-Path -LiteralPath (Join-Path $scriptDir 'SKILL.md') -PathType Leaf)) {
        $isInRepo = $true
    }
    $sourceDir = $scriptDir

    $useExisting = $false
    $sourceFull = [System.IO.Path]::GetFullPath($sourceDir).TrimEnd([char[]]@('\', '/'))
    $destinationFull = $destination.TrimEnd([char[]]@('\', '/'))
    if ($isInRepo -and ($sourceFull -ieq $destinationFull)) {
        $useExisting = $true
    }
    elseif (Test-Path -LiteralPath $destination) {
        if (-not (Test-Path -LiteralPath $destination -PathType Container)) {
            throw ("The destination exists and is not a folder: {0}" -f $destination)
        }
        if ($Yes) {
            $existingChoice = 1
        }
        else {
            Write-Host ''
            Write-Warn ("Destination already exists: {0}" -f $destination)
            Write-Host '  [1] Replace it with a fresh copy'
            Write-Host '  [2] Keep the existing folder and continue'
            Write-Host '  [3] Cancel setup'
            $existingChoice = Read-MenuChoice -Prompt 'Select [1-3]' -Min 1 -Max 3 -Default 2
        }
        if ($existingChoice -eq 1) {
            Write-Step ("Replacing the files at {0} (data files are kept)..." -f $destination)
            $preservedDataDir = Join-Path ([System.IO.Path]::GetTempPath()) ('gh-tool-data-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
            $null = New-Item -ItemType Directory -Path $preservedDataDir -Force
            foreach ($dataName in $DataFileNames) {
                $dataPath = Join-Path $destination $dataName
                if (Test-Path -LiteralPath $dataPath -PathType Leaf) { Copy-Item -LiteralPath $dataPath -Destination (Join-Path $preservedDataDir $dataName) -Force }
            }
            Remove-Item -LiteralPath $destination -Recurse -Force
        }
        elseif ($existingChoice -eq 2) {
            $useExisting = $true
        }
        else {
            Cancel-Setup
        }
    }

    if ($useExisting) {
        Write-Step ("Using existing folder at {0}..." -f $destination)
        if (-not (Test-Path -LiteralPath (Join-Path $destination 'gh-tool.ps1') -PathType Leaf)) {
            throw ("The existing folder does not contain gh-tool.ps1: {0}" -f $destination)
        }
    }
    elseif ($isInRepo) {
        Write-Step ("Copying the current gh-tool folder to {0}..." -f $destination)
        Copy-InstallFolder -Source $sourceDir -Destination $destination
    }
    else {
        $tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('gh-tool-setup-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
        $null = New-Item -ItemType Directory -Path $tempRoot -Force
        $cloneDir = Get-RepoFolderFromGitHub -TempRoot $tempRoot

        Write-Step ("Moving folder to {0}..." -f $destination)
        Move-InstallFolder -Source $cloneDir -Destination $destination
    }

    if (-not (Test-Path -LiteralPath (Join-Path $destination 'gh-tool.ps1') -PathType Leaf)) {
        throw ("gh-tool.ps1 was not found in {0}" -f $destination)
    }
    if (-not $useExisting) {
        # Installed copies do not need git metadata; keeping it out avoids
        # accidental git commands inside the tool folder.
        $installedGitDir = Join-Path $destination '.git'
        if (Test-Path -LiteralPath $installedGitDir) {
            Remove-Item -LiteralPath $installedGitDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    if ($preservedDataDir -and (Test-Path -LiteralPath $preservedDataDir -PathType Container)) {
        foreach ($saved in @(Get-ChildItem -LiteralPath $preservedDataDir -File)) {
            $restorePath = Join-Path $destination $saved.Name
            if (-not (Test-Path -LiteralPath $restorePath)) { Copy-Item -LiteralPath $saved.FullName -Destination $restorePath -Force }
        }
        Remove-Item -LiteralPath $preservedDataDir -Recurse -Force -ErrorAction SilentlyContinue
        $preservedDataDir = ''
    }

    $ghToolPath = Join-Path $destination 'gh-tool.ps1'
    $skillFile = Join-Path $destination 'SKILL.md'

    if (Test-Path -LiteralPath $skillFile -PathType Leaf) {
        Update-SkillReferences -ToolDir $destination
    }
    else {
        Write-Warn 'SKILL.md was not found in the install folder.'
    }

    if ($SkipSkill) {
        Write-Info 'Skipping agent skill install.'
    }
    elseif (Test-Path -LiteralPath $skillFile -PathType Leaf) {
        $targets = @(Get-SkillTargets)

        $installSkill = $true
        if (-not $Yes) {
            $installSkill = Read-YesNo -Prompt 'Install the agent skill file (SKILL.md)?' -DefaultYes $true
        }

        if ($installSkill) {
            Write-Host ''
            Write-Info 'Agent skill locations:'
            $defaultTarget = 1
            for ($index = 0; $index -lt $targets.Count; $index++) {
                $target = $targets[$index]
                $detectedText = if ($target.Detected) { ' (detected)' } else { '' }
                Write-Host ("  [{0}] {1}{2}" -f ($index + 1), $target.Name, $detectedText)
                Write-Host ("      {0}" -f $target.Path) -ForegroundColor DarkGray
            }

            $selected = @($defaultTarget)
            if (-not $Yes) {
                $selected = @(Read-SkillSelection -Count $targets.Count -DefaultChoice $defaultTarget)
            }

            foreach ($selection in $selected) {
                $target = $targets[$selection - 1]
                $targetDir = Split-Path -Parent $target.Path
                if (-not (Test-Path -LiteralPath $targetDir)) {
                    $null = New-Item -ItemType Directory -Path $targetDir -Force
                }
                $sameFile = $false
                if (Test-Path -LiteralPath $target.Path -PathType Leaf) {
                    $sourceFull = [System.IO.Path]::GetFullPath($skillFile)
                    $targetFull = [System.IO.Path]::GetFullPath($target.Path)
                    if ($sourceFull -ieq $targetFull) { $sameFile = $true }
                }
                if ($sameFile) {
                    Write-Ok ("{0} skill is already in place: {1}" -f $target.Name, $target.Path)
                }
                else {
                    Copy-Item -LiteralPath $skillFile -Destination $target.Path -Force
                    Write-Ok ("Installed {0} skill: {1}" -f $target.Name, $target.Path)
                }
                $installedSkillPaths += $target.Path
            }
        }
    }

    # -----------------------------------------------------------------------
    # Phase 2: GitHub accounts
    # -----------------------------------------------------------------------
    Write-Phase 2 'GitHub accounts'

    if ($SkipAccounts) {
        Write-Info 'Skipping account setup.'
    }
    else {
        try { Set-LauncherOffered -ToolDir $destination }
        catch { Write-Warn 'Could not prepare the tool state file.' }

        $addedAccounts = @()
        while ($true) {
            $username = Read-GitHubUsername
            $accountsInfo = Get-AccountsInfo -ToolDir $destination
            $alreadyExists = $accountsInfo.Ids -contains $username

            if ($alreadyExists) {
                Write-Info ("Account '{0}' already exists. You can update its token." -f $username)
            }
            else {
                Write-Host ''
                Write-Info 'Create a GitHub classic token here (scopes repo and workflow are prefilled):'
                Write-Host '  https://github.com/settings/tokens/new?scopes=repo,workflow&description=gh-tool' -ForegroundColor White
                Write-Info 'Set expiration to "No expiration" so the tool keeps working.'
                Write-Info 'The token input is hidden and stored only in gh-accounts.json.'
                Write-Host ''
                $code = Invoke-ToolCommand -ToolPath $ghToolPath -ToolArgs @('aa', $username)
                if ($code -ne 0) {
                    Write-Warn ("Could not add account '{0}'." -f $username)
                    if ($Yes) { throw ("Could not add account '{0}'." -f $username) }
                    if (-not (Read-YesNo -Prompt 'Try a different username?' -DefaultYes $true)) { Cancel-Setup }
                    continue
                }
            }

            $tokenSaved = $false
            while (-not $tokenSaved) {
                $code = Invoke-ToolCommand -ToolPath $ghToolPath -ToolArgs @('at', $username)
                if ($code -eq 0) {
                    $tokenSaved = $true
                    Write-Ok ("Token saved for '{0}'." -f $username)
                }
                else {
                    Write-Warn 'The token was not saved.'
                    if ($Yes) { throw ("Could not save the token for '{0}'." -f $username) }
                    if (-not (Read-YesNo -Prompt 'Try entering the token again?' -DefaultYes $true)) { Cancel-Setup }
                }
            }

            $accountsInfo = Get-AccountsInfo -ToolDir $destination
            if (-not $accountsInfo.Default) {
                $code = Invoke-ToolCommand -ToolPath $ghToolPath -ToolArgs @('au', $username)
                if ($code -eq 0) { Write-Ok ("Active account is now '{0}'." -f $username) }
            }
            elseif ($accountsInfo.Default -ne $username) {
                if (-not $Yes) {
                    $makeDefault = Read-YesNo -Prompt ("Make '{0}' the default account instead of '{1}'?" -f $username, $accountsInfo.Default) -DefaultYes $false
                    if ($makeDefault) {
                        $code = Invoke-ToolCommand -ToolPath $ghToolPath -ToolArgs @('au', $username)
                        if ($code -eq 0) { Write-Ok ("Active account is now '{0}'." -f $username) }
                    }
                }
            }

            if ($addedAccounts -notcontains $username) { $addedAccounts += $username }

            if ($Yes) { break }
            if (-not (Read-YesNo -Prompt 'Add another GitHub account?' -DefaultYes $false)) { break }
        }

        if ($addedAccounts.Count -gt 0 -and -not $Yes) {
            if (Read-YesNo -Prompt 'Verify the saved token(s) with GitHub now?' -DefaultYes $true) {
                Write-Step 'Checking tokens with GitHub...'
                $code = Invoke-ToolCommand -ToolPath $ghToolPath -ToolArgs @('av')
                if ($code -ne 0) {
                    Write-Warn ("Token verification reported a problem. Rerun it later with: & '{0}' av" -f $ghToolPath)
                }
            }
        }
    }

    # -----------------------------------------------------------------------
    # Phase 3: launcher + health check + summary
    # -----------------------------------------------------------------------
    Write-Phase 3 'Finish'

    $launcherInstalled = $false
    if (-not $SkipLauncherPrompt) {
        $installLauncher = $true
        if (-not $Yes) {
            $installLauncher = Read-YesNo -Prompt "Install the short 'g' command in your PowerShell profile?" -DefaultYes $true
        }
        if ($installLauncher) {
            Write-Step 'Installing the g launcher...'
            $code = Invoke-ToolCommand -ToolPath $ghToolPath -ToolArgs @('ins')
            if ($code -eq 0) {
                $launcherInstalled = $true
                Write-Ok 'Launcher installed. Open a new PowerShell window to use g.'
            }
            else {
                Write-Warn ("Launcher install did not finish. Run later: & '{0}' ins" -f $ghToolPath)
            }
        }
    }

    if (-not $SkipHealthCheck) {
        Write-Step 'Running the health check (dr)...'
        $previousLocation = Get-Location
        try {
            Set-Location -LiteralPath $destination
            $code = Invoke-ToolCommand -ToolPath $ghToolPath -ToolArgs @('dr')
        }
        finally {
            Set-Location -LiteralPath $previousLocation
        }
        if ($code -eq 0) {
            Write-Ok 'Health check passed.'
        }
        else {
            Write-Warn ("Health check reported issues. Rerun it with: & '{0}' dr" -f $ghToolPath)
        }
    }

    Write-Host ''
    Write-Host 'Setup complete.' -ForegroundColor Green
    Write-Host ("  Install folder : {0}" -f $destination)
    foreach ($skillPath in $installedSkillPaths) {
        Write-Host ("  Skill          : {0}" -f $skillPath)
    }
    $finalAccounts = Get-AccountsInfo -ToolDir $destination
    if ($finalAccounts.Ids.Count -gt 0) {
        $activeLabel = if ($finalAccounts.Default) { $finalAccounts.Default } else { 'none' }
        Write-Host ("  Accounts       : {0} ({1} saved, active: {2})" -f ($finalAccounts.Ids -join ', '), $finalAccounts.Ids.Count, $activeLabel)
        Write-Host ("  Accounts file  : {0}" -f $finalAccounts.Path)
    }
    Write-Host ''
    Write-Info 'Next steps:'
    if ($launcherInstalled) {
        Write-Host '  - Open a new PowerShell window and run: g h' -ForegroundColor Gray
    }
    Write-Host ("  - Cheat sheet: & '{0}' h" -f $ghToolPath) -ForegroundColor Gray
    Write-Host ("  - Read the docs: {0}" -f (Join-Path $destination 'README.md')) -ForegroundColor Gray
    }
}
catch {
    if ($_.Exception -is [System.OperationCanceledException]) {
        Write-Info 'Setup cancelled.'
    }
    else {
        Write-Fail $_.Exception.Message
        if ($_.ScriptStackTrace) {
            Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray
        }
        $exitCode = 1
    }
}
finally {
    if ($tempRoot -and (Test-Path -LiteralPath $tempRoot)) {
        try { Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue }
        catch { }
    }
}

if ($scriptPath) {
    exit $exitCode
}
