# ----------------------------------------------------------------------------
# gw: git worktrees, stored beside the repository
# ----------------------------------------------------------------------------
# Default location for a branch worktree: <repo-parent>\<repo>-worktrees\<branch>
function ConvertTo-NormalizedPath {
    param([Parameter(Mandatory)][string]$Path)
    $full = [System.IO.Path]::GetFullPath($Path)
    return $full.TrimEnd('\', '/')
}

function Get-WorktreeEntries {
    param([Parameter(Mandatory)]$Context)
    $result = Invoke-GitCommand -Arguments @('worktree', 'list', '--porcelain') -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Listing worktrees'

    $entries = [System.Collections.Generic.List[object]]::new()
    $current = $null
    foreach ($line in @($result.Output)) {
        if ($line.StartsWith('worktree ')) {
            if ($current) { $entries.Add([pscustomobject]$current) }
            $current = [ordered]@{
                Path     = ConvertTo-NormalizedPath -Path $line.Substring(9)
                Branch   = ''
                Detached = $false
                Locked   = $false
                Prunable = $false
            }
        }
        elseif (-not $current) { continue }
        elseif ($line.StartsWith('branch ')) {
            $ref = $line.Substring(7)
            if ($ref.StartsWith('refs/heads/')) { $ref = $ref.Substring(11) }
            $current.Branch = $ref
        }
        elseif ($line -eq 'detached') { $current.Detached = $true }
        elseif ($line -eq 'locked' -or $line.StartsWith('locked ')) { $current.Locked = $true }
        elseif ($line -eq 'prunable' -or $line.StartsWith('prunable ')) { $current.Prunable = $true }
    }
    if ($current) { $entries.Add([pscustomobject]$current) }
    return @($entries)
}

function Get-DefaultWorktreePath {
    param(
        [Parameter(Mandatory)][object[]]$Entries,
        [Parameter(Mandatory)][string]$Branch
    )
    if ($Entries.Count -eq 0) {
        throw (New-ToolException -Message 'The main repository working tree could not be found.' -Hint 'Run this inside the repository.')
    }
    $mainRoot = $Entries[0].Path
    $parent = Split-Path -Parent $mainRoot
    $repoName = Split-Path -Leaf $mainRoot
    $base = Join-Path $parent "$repoName-worktrees"
    return (Join-Path $base $Branch)
}

function Find-WorktreeEntry {
    param(
        [Parameter(Mandatory)][object[]]$Entries,
        [Parameter(Mandatory)][string]$Target
    )
    $normalizedTarget = $null
    try { $normalizedTarget = ConvertTo-NormalizedPath -Path $Target } catch { $normalizedTarget = $null }
    foreach ($entry in $Entries) {
        if ($entry.Branch -and $entry.Branch -eq $Target) { return $entry }
        if ($normalizedTarget -and $entry.Path -eq $normalizedTarget) { return $entry }
    }
    return $null
}

function Invoke-WorktreeAdd {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$StepName,
        [Parameter(Mandatory)][string[]]$Words
    )
    $branch = [string](@($Words) | Select-Object -First 1)
    if (-not $branch) {
        throw (New-ToolException -Message 'gw add needs a branch name.' -Hint 'Usage: gw add <branch> [--from <ref>]')
    }
    $check = Invoke-GitCommand -Arguments @('check-ref-format', '--branch', $branch) -WorkingDirectory $Context.Repository.Root
    if ($check.ExitCode -ne 0) {
        throw (New-ToolException -Message "'$branch' is not a valid branch name." -Hint 'Use letters, digits, ., _, - and / (for example: feature/login).')
    }

    $entries = Get-WorktreeEntries -Context $Context
    $mainRoot = $entries[0].Path
    $path = Get-DefaultWorktreePath -Entries $entries -Branch $branch
    $existing = Find-WorktreeEntry -Entries $entries -Target $branch
    if ($existing) {
        throw (New-ToolException -Message "Branch '$branch' already has a worktree at $($existing.Path)." -Hint 'List worktrees with: gw')
    }
    if (Test-Path -LiteralPath $path) {
        throw (New-ToolException -Message "The worktree path already exists: $path" -Hint 'Remove or move that folder, or pick another branch name.')
    }

    $branchExists = Test-GitRefExists -Ref "refs/heads/$branch" -Root $mainRoot
    $arguments = @('worktree', 'add')
    if ($branchExists) {
        $arguments += @($path, $branch)
    }
    else {
        $startPoint = [string]$Context.Options.From
        if (-not $startPoint) { $startPoint = 'HEAD' }
        $arguments += @('-b', $branch, $path, $startPoint)
    }

    if (-not $Context.Options.DryRun) {
        $parent = Split-Path -Parent $path
        if ($parent -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
            $null = New-Item -ItemType Directory -Path $parent -Force
        }
    }
    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Adding worktree '$branch'" | Out-Null
    Complete-Step -Context $Context -Name $StepName -Detail "worktree for '$branch' -> $path"
    if (-not $Context.Options.DryRun) {
        Write-LogInfo "Open a terminal there with: cd `"$path`""
    }
}

function Invoke-WorktreeRemove {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$StepName,
        [Parameter(Mandatory)][string[]]$Words
    )
    $target = [string](@($Words) | Select-Object -First 1)
    if (-not $target) {
        throw (New-ToolException -Message 'gw remove needs a branch name or worktree path.' -Hint 'Usage: gw remove <branch|path> [--force]')
    }
    $entries = Get-WorktreeEntries -Context $Context
    $entry = Find-WorktreeEntry -Entries $entries -Target $target
    if (-not $entry) {
        throw (New-ToolException -Message "No worktree matches '$target'." -Hint 'List worktrees with: gw')
    }
    if ($entry.Path -eq $entries[0].Path) {
        throw (New-ToolException -Message 'The main working tree cannot be removed.' -Hint 'Remove a linked worktree instead.')
    }

    $dirty = $false
    $status = Invoke-GitCommand -Arguments @('status', '--porcelain') -WorkingDirectory $entry.Path
    if ($status.ExitCode -eq 0 -and @($status.Output).Count -gt 0) { $dirty = $true }
    if ($dirty -and -not $Context.Options.Force) {
        throw (New-ToolException -Message "The worktree at $($entry.Path) has uncommitted changes." -Hint 'Commit or stash them, or pass --force to discard them.')
    }
    if ($dirty) {
        Confirm-DestructiveAction -Options $Context.Options -Description "Force-removing the worktree at $($entry.Path) discards its uncommitted changes."
    }

    $arguments = @('worktree', 'remove')
    if ($Context.Options.Force) { $arguments += '--force' }
    $arguments += $entry.Path
    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Removing worktree $($entry.Path)" | Out-Null
    $label = if ($entry.Branch) { $entry.Branch } else { $entry.Path }
    Complete-Step -Context $Context -Name $StepName -Detail "removed worktree '$label'"
}

function Invoke-QuickWorktree {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $values = @($options.Values | Where-Object { $_ })
    $subcommand = 'list'
    $rest = @()
    if ($values.Count -gt 0) {
        $first = ([string]$values[0]).ToLowerInvariant()
        if ($first -in @('list', 'ls')) { $subcommand = 'list'; $rest = @($values | Select-Object -Skip 1) }
        elseif ($first -in @('add', 'new')) { $subcommand = 'add'; $rest = @($values | Select-Object -Skip 1) }
        elseif ($first -in @('remove', 'rm')) { $subcommand = 'remove'; $rest = @($values | Select-Object -Skip 1) }
        elseif ($first -eq 'prune') { $subcommand = 'prune'; $rest = @($values | Select-Object -Skip 1) }
        else { $subcommand = 'add'; $rest = $values }
    }

    if ($subcommand -eq 'list') {
        $entries = Get-WorktreeEntries -Context $Context
        Write-Host ''
        foreach ($entry in $entries) {
            $branchLabel = if ($entry.Branch) { $entry.Branch } elseif ($entry.Detached) { '(detached)' } else { '(bare)' }
            $marker = if ($entry.Path -eq $entries[0].Path) { '*' } else { ' ' }
            $color = if ($entry.Path -eq $entries[0].Path) { 'Green' } else { 'Gray' }
            Write-Host ("  {0} {1,-24} {2}" -f $marker, $branchLabel, $entry.Path) -ForegroundColor $color
        }
        Write-Host ''
        $Context.Report.Quiet = $true
        return
    }

    $stepName = switch ($subcommand) {
        'add' { 'Add worktree' }
        'remove' { 'Remove worktree' }
        default { 'Prune worktrees' }
    }
    Enter-Step -Report $Context.Report -Name $stepName
    switch ($subcommand) {
        'add' { Invoke-WorktreeAdd -Context $Context -StepName $stepName -Words $rest }
        'remove' { Invoke-WorktreeRemove -Context $Context -StepName $stepName -Words $rest }
        'prune' {
            Invoke-GitMutation -Context $Context -Arguments @('worktree', 'prune') -Operation 'Pruning worktrees' | Out-Null
            Complete-Step -Context $Context -Name $stepName -Detail 'removed stale worktree records'
        }
    }
}
