# ----------------------------------------------------------------------------
# skill: list, install, and locate the agent skill file (SKILL.md)
# ----------------------------------------------------------------------------
function Get-SkillUserHome {
    $override = [string]$env:GH_TOOL_SKILL_HOME
    if ($override) { return $override }
    $userHome = [Environment]::GetFolderPath('UserProfile')
    if (-not $userHome) { $userHome = $HOME }
    return [string]$userHome
}

function Get-SkillSourcePath {
    return (Join-Path (Get-ToolDirectory) $SKILL_FILE_NAME)
}

function Join-SkillTargetPath {
    param([Parameter(Mandatory)][string]$UserHome, [Parameter(Mandatory)][string[]]$Parts)
    $path = $UserHome
    foreach ($part in $Parts) { $path = Join-Path $path $part }
    return $path
}

function Get-SkillTargets {
    $userHome = Get-SkillUserHome
    $targets = [System.Collections.Generic.List[object]]::new()
    foreach ($definition in $SKILL_TARGETS) {
        $path = Join-SkillTargetPath -UserHome $userHome -Parts $definition.Parts
        $parentDirectory = Join-SkillTargetPath -UserHome $userHome -Parts @($definition.Parts[0])
        $targets.Add([pscustomobject]@{
                Name      = $definition.Name
                Id        = $definition.Id
                Path      = $path
                Detected  = (Test-Path -LiteralPath $parentDirectory -PathType Container)
                Installed = (Test-Path -LiteralPath $path -PathType Leaf)
            })
    }
    return @($targets)
}

function Find-SkillTarget {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Targets, [Parameter(Mandatory)][string]$Token)
    $needle = $Token.Trim().ToLowerInvariant()
    foreach ($target in $Targets) {
        if ($needle -eq $target.Id.ToLowerInvariant()) { return $target }
        if ($needle -eq $target.Name.ToLowerInvariant().Replace(' ', '')) { return $target }
    }
    $known = @($Targets | ForEach-Object { $_.Id }) -join ', '
    throw (New-ToolException -Message "Unknown agent skill target '$Token'." -Hint "Known targets: $known, or all.")
}

function Update-SkillContentPaths {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Content,
        [string]$ScriptPath = '',
        [string]$RootPath = ''
    )
    if (-not $ScriptPath) { $ScriptPath = [string]$script:ToolEntryPath }
    if (-not $RootPath) { $RootPath = Get-ToolDirectory }
    $escapedPlaceholderScript = $SKILL_PLACEHOLDER_SCRIPT_PATH.Replace('\', '\\')
    $escapedPlaceholderRoot = $SKILL_PLACEHOLDER_ROOT_PATH.Replace('\', '\\')
    $updated = $Content.Replace($SKILL_PLACEHOLDER_SCRIPT_PATH, $ScriptPath).Replace($SKILL_PLACEHOLDER_ROOT_PATH, $RootPath)
    return $updated.Replace($escapedPlaceholderScript, $ScriptPath.Replace('\', '\\')).Replace($escapedPlaceholderRoot, $RootPath.Replace('\', '\\'))
}

function Write-SkillFile {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][AllowEmptyString()][string]$Content)
    $directory = Split-Path -Parent $Path
    if ($directory -and -not (Test-Path -LiteralPath $directory -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $directory -Force
    }
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

function Update-InstalledSkillCopies {
    param([Parameter(Mandatory)][string]$SkillPath)
    $updated = [System.Collections.Generic.List[string]]::new()
    if (-not (Test-Path -LiteralPath $SkillPath -PathType Leaf)) { return @() }
    $content = [System.IO.File]::ReadAllText($SkillPath)
    foreach ($target in @(Get-SkillTargets)) {
        if (-not $target.Installed) { continue }
        $existing = [System.IO.File]::ReadAllText($target.Path)
        if ($existing -ne $content) {
            [System.IO.File]::WriteAllText($target.Path, $content, [System.Text.UTF8Encoding]::new($false))
            $updated.Add($target.Path)
        }
    }
    return @($updated)
}

function Show-SkillList {
    param([Parameter(Mandatory)]$Context)
    $sourcePath = Get-SkillSourcePath
    $sourceState = if (Test-Path -LiteralPath $sourcePath -PathType Leaf) { 'found' } else { 'missing' }
    Write-Host ''
    Write-Host '  Agent skill targets' -ForegroundColor Cyan
    Write-Host ("  Source       {0} ({1})" -f $sourcePath, $sourceState)
    foreach ($target in @(Get-SkillTargets)) {
        $state = if ($target.Installed) { 'installed' } else { 'not installed' }
        $detected = if ($target.Detected) { 'detected' } else { 'no folder yet' }
        Write-Host ('  {0,-12} {1,-14} {2}  ({3})' -f $target.Name, $state, $target.Path, $detected)
    }
    Write-Host ''
    Write-Host '  Install with: skill install <opencode|claude|codex|all>' -ForegroundColor DarkGray
    $Context.Report.Quiet = $true
}

function Show-SkillPath {
    param([Parameter(Mandatory)]$Context, [AllowEmptyCollection()][string[]]$Targets = @())
    $Context.Report.Quiet = $true
    if ($Targets.Count -eq 0) {
        Write-Host (Get-SkillSourcePath)
        return
    }
    $allTargets = @(Get-SkillTargets)
    $target = Find-SkillTarget -Targets $allTargets -Token $Targets[0]
    Write-Host $target.Path
}

function Install-Skill {
    param([Parameter(Mandatory)]$Context, [AllowEmptyCollection()][string[]]$Requested = @())
    $stepName = 'Install agent skill'
    Enter-Step -Report $Context.Report -Name $stepName

    $sourcePath = Get-SkillSourcePath
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw (New-ToolException -Message "$SKILL_FILE_NAME was not found in $(Get-ToolDirectory)." -Hint 'Keep SKILL.md next to gh-tool.ps1.')
    }

    $allTargets = @(Get-SkillTargets)
    $selected = [System.Collections.Generic.List[object]]::new()
    if ($Requested.Count -eq 0) {
        foreach ($target in $allTargets) {
            if ($target.Detected -or $target.Installed) { $selected.Add($target) }
        }
        if ($selected.Count -eq 0) {
            $known = @($allTargets | ForEach-Object { $_.Id }) -join ', '
            throw (New-ToolException -Message 'No agent skill folder was detected on this machine.' -Hint "Name a target to create one: skill install $known")
        }
    }
    else {
        foreach ($token in $Requested) {
            if ($token.Trim().ToLowerInvariant() -eq 'all') {
                foreach ($target in $allTargets) { if (-not $selected.Contains($target)) { $selected.Add($target) } }
                continue
            }
            $target = Find-SkillTarget -Targets $allTargets -Token $token
            if (-not $selected.Contains($target)) { $selected.Add($target) }
        }
    }

    $content = Update-SkillContentPaths -Content ([System.IO.File]::ReadAllText($sourcePath))
    if (-not $content.Contains([string]$script:ToolEntryPath)) {
        Write-LogWarning "$SKILL_FILE_NAME does not mention $($script:ToolEntryPath); its path references may be stale."
    }

    if ($Context.Options.DryRun) {
        foreach ($target in $selected) { Write-LogDryRun "write $($target.Path)" }
        Complete-Step -Context $Context -Name $stepName -Detail "would install for $(@($selected | ForEach-Object { $_.Name }) -join ', ')"
        return
    }

    $results = [System.Collections.Generic.List[string]]::new()
    foreach ($target in $selected) {
        $changed = $true
        if ($target.Installed) {
            $existing = [System.IO.File]::ReadAllText($target.Path)
            if ($existing -eq $content) { $changed = $false }
        }
        if ($changed) { Write-SkillFile -Path $target.Path -Content $content }
        $state = if ($changed) { 'installed' } else { 'up to date' }
        $results.Add("$($target.Name) ($state)")
        Write-LogInfo "$($target.Name): $($target.Path) [$state]"
    }
    Complete-Step -Context $Context -Name $stepName -Detail ($results -join '; ')
}

function Invoke-QuickSkill {
    param([Parameter(Mandatory)]$Context)
    $values = @($Context.Options.Values)
    $subcommand = if ($values.Count -gt 0) { ([string]$values[0]).ToLowerInvariant() } else { 'list' }
    $rest = @($values | Select-Object -Skip 1)
    switch ($subcommand) {
        'list' { Show-SkillList -Context $Context }
        'path' { Show-SkillPath -Context $Context -Targets ([string[]]$rest) }
        'install' { Install-Skill -Context $Context -Requested ([string[]]$rest) }
        default {
            throw (New-ToolException -Message "Unknown skill command '$subcommand'." -Hint 'Usage: skill [list|install|path] [opencode|claude|codex|all]')
        }
    }
}
