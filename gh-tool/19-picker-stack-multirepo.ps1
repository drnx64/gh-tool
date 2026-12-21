# ----------------------------------------------------------------------------
# pk (numbered picker), sk (stacked branches), mr (the same read-only verb in many repositories)
# ----------------------------------------------------------------------------
$STACK_PARENT_KEY = 'ghtoolparent'
$STACK_BASE_KEY = 'ghtoolbase'
$MULTI_REPOSITORY_VERBS = @('st', 'lo', 'bl', 'sy', 'pl', 'sc', 'df', 'sl')
$MAX_MULTI_REPOSITORIES = 50

# --- picker --------------------------------------------------------------------
function Read-NumberedChoice {
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][string[]]$Labels
    )
    if (-not (Test-CanPromptUser)) {
        throw (New-ToolException -Message 'The picker needs a terminal to ask you.' -Hint 'Run it yourself, or use the direct verbs (br, ck, sp).')
    }
    Write-Host ''
    Write-Host "  $Title" -ForegroundColor Cyan
    for ($index = 0; $index -lt $Labels.Count; $index++) { Write-Host ('  {0,2}) {1}' -f ($index + 1), $Labels[$index]) }
    $answer = Read-Host '  Number (blank cancels)'
    if ([string]::IsNullOrWhiteSpace($answer)) { return -1 }
    $number = 0
    if (-not [int]::TryParse($answer.Trim(), [ref]$number) -or $number -lt 1 -or $number -gt $Labels.Count) {
        throw (New-ToolException -Message "'$answer' is not one of the numbers shown.")
    }
    return ($number - 1)
}

function Invoke-PickBranch {
    param([Parameter(Mandatory)]$Context)
    $format = '--format=%(refname:short)|%(committerdate:relative)|%(subject)'
    $rows = @((Invoke-GitCommand -Arguments @('for-each-ref', '--sort=-committerdate', 'refs/heads', $format) -WorkingDirectory $Context.Repository.Root).Output | Where-Object { $_ })
    if ($rows.Count -eq 0) { throw (New-ToolException -Message 'There are no local branches.') }
    $names = @($rows | ForEach-Object { ([string]$_).Split('|')[0] })
    $labels = @($rows | ForEach-Object { $p = ([string]$_).Split('|', 3); '{0,-28}{1,-16}{2}' -f $p[0], $p[1], $p[2] })
    $index = Read-NumberedChoice -Title 'Switch to which branch?' -Labels $labels
    if ($index -lt 0) { return 'cancelled' }
    Invoke-GitMutation -Context $Context -Arguments @('switch', $names[$index]) -Operation "Switching to '$($names[$index])'" | Out-Null
    return "on '$($names[$index])'"
}

function Invoke-PickStash {
    param([Parameter(Mandatory)]$Context)
    $rows = @((Invoke-GitCommand -Arguments @('stash', 'list', '--format=%gd|%cr|%gs') -WorkingDirectory $Context.Repository.Root).Output | Where-Object { $_ })
    if ($rows.Count -eq 0) { throw (New-ToolException -Message 'There are no stashes.') }
    $references = @($rows | ForEach-Object { ([string]$_).Split('|')[0] })
    $labels = @($rows | ForEach-Object { $p = ([string]$_).Split('|', 3); '{0,-12}{1,-16}{2}' -f $p[0], $p[1], $p[2] })
    $index = Read-NumberedChoice -Title 'Which stash?' -Labels $labels
    if ($index -lt 0) { return 'cancelled' }
    $reference = $references[$index]

    $action = (Read-Host '  a = apply (keep it), p = pop (apply and remove), d = drop').Trim().ToLowerInvariant()
    switch ($action) {
        'a' { Invoke-GitMutation -Context $Context -Arguments @('stash', 'apply', $reference) -Operation 'Applying the stash' | Out-Null; return "applied $reference" }
        'p' { Invoke-GitMutation -Context $Context -Arguments @('stash', 'pop', $reference) -Operation 'Popping the stash' | Out-Null; return "popped $reference" }
        'd' {
            Confirm-DestructiveAction -Options $Context.Options -Description "Dropping $reference deletes that stash for good."
            Invoke-GitMutation -Context $Context -Arguments @('stash', 'drop', $reference) -Operation 'Dropping the stash' | Out-Null
            return "dropped $reference"
        }
        default { return 'cancelled' }
    }
}

function Invoke-QuickPick {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pick'
    Enter-Step -Report $Context.Report -Name $stepName
    $kind = (Get-FirstValueLowercase -Values $Context.Options.Values)
    if (-not $kind) { $kind = 'branches' }
    $detail = switch -Regex ($kind) {
        '^b' { Invoke-PickBranch -Context $Context }
        '^s' { Invoke-PickStash -Context $Context }
        default { throw (New-ToolException -Message "Cannot pick '$kind'." -Hint 'Use: pk branches | pk stashes') }
    }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

# --- stacked branches ----------------------------------------------------------
function Get-StackParent {
    param([Parameter(Mandatory)][string]$Root, [Parameter(Mandatory)][string]$Branch)
    return [string](Get-GitOutputOrNull -Arguments @('config', '--get', "branch.$Branch.$STACK_PARENT_KEY") -WorkingDirectory $Root)
}

function Get-StackMap {
    param([Parameter(Mandatory)][string]$Root)
    $children = @{}
    $branches = @((Invoke-GitCommand -Arguments @('for-each-ref', 'refs/heads', '--format=%(refname:short)') -WorkingDirectory $Root).Output | Where-Object { $_ })
    foreach ($branch in $branches) {
        $parent = Get-StackParent -Root $Root -Branch $branch
        if (-not $parent) { continue }
        if (-not $children.ContainsKey($parent)) { $children[$parent] = [System.Collections.Generic.List[string]]::new() }
        $children[$parent].Add($branch)
    }
    return $children
}

function Write-StackTree {
    param(
        [Parameter(Mandatory)][hashtable]$Children,
        [Parameter(Mandatory)][string]$Branch,
        [Parameter(Mandatory)][string]$CurrentBranch,
        [int]$Depth = 0
    )
    $marker = if ($Branch -eq $CurrentBranch) { '*' } else { ' ' }
    Write-Host ('  {0}{1} {2}' -f ('  ' * $Depth), $marker, $Branch)
    if (-not $Children.ContainsKey($Branch)) { return }
    foreach ($child in $Children[$Branch]) { Write-StackTree -Children $Children -Branch $child -CurrentBranch $CurrentBranch -Depth ($Depth + 1) }
}

function Show-Stack {
    param([Parameter(Mandatory)]$Context)
    $root = $Context.Repository.Root
    $children = Get-StackMap -Root $root
    $current = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)
    Write-Host ''
    if ($children.Count -eq 0) {
        Write-Host '  No stacked branches yet. Start one with: sk <name>' -ForegroundColor DarkGray
        return
    }
    $roots = @($children.Keys | Where-Object { -not (Get-StackParent -Root $root -Branch $_) })
    foreach ($stackRoot in $roots) { Write-StackTree -Children $children -Branch $stackRoot -CurrentBranch $current }
}

function New-StackedBranch {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Name)
    $root = $Context.Repository.Root
    $parent = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)
    if (-not $parent) { throw (New-ToolException -Message 'Stack from a branch, not a detached HEAD.') }
    $parentTip = [string](Get-GitOutputOrNull -Arguments @('rev-parse', $parent) -WorkingDirectory $root)

    Invoke-GitMutation -Context $Context -Arguments @('switch', '-c', $Name) -Operation "Creating '$Name'" | Out-Null
    Invoke-GitMutation -Context $Context -Arguments @('config', "branch.$Name.$STACK_PARENT_KEY", $parent) -Operation 'Recording the parent' | Out-Null
    Invoke-GitMutation -Context $Context -Arguments @('config', "branch.$Name.$STACK_BASE_KEY", $parentTip) -Operation 'Recording the base' | Out-Null
    return "'$Name' stacked on '$parent'"
}

function Sync-StackBranch {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Parent, [Parameter(Mandatory)][string]$Branch)
    $root = $Context.Repository.Root
    $base = [string](Get-GitOutputOrNull -Arguments @('config', '--get', "branch.$Branch.$STACK_BASE_KEY") -WorkingDirectory $root)
    $parentTip = [string](Get-GitOutputOrNull -Arguments @('rev-parse', $Parent) -WorkingDirectory $root)
    if ($base -eq $parentTip) { return $false }

    $arguments = if ($base) { @('rebase', '--onto', $Parent, $base, $Branch) } else { @('rebase', $Parent, $Branch) }
    if ($Context.Options.DryRun) { Write-LogDryRun ('git ' + ($arguments -join ' ')); return $true }

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $root
    if ($result.ExitCode -ne 0) {
        throw (New-ToolException -Message "Rebasing '$Branch' onto '$Parent' stopped on a conflict." -Hint 'Fix the files, then: git add <files> ; git rebase --continue ; sk sync   (or back out with: cf abort)' -Details @($result.Output | Select-Object -Last 6))
    }
    Invoke-GitMutation -Context $Context -Arguments @('config', "branch.$Branch.$STACK_BASE_KEY", $parentTip) -Operation 'Recording the new base' | Out-Null
    return $true
}

function Sync-Stack {
    param([Parameter(Mandatory)]$Context)
    $root = $Context.Repository.Root
    $original = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)
    $children = Get-StackMap -Root $root
    $queue = [System.Collections.Generic.Queue[string]]::new()
    foreach ($stackRoot in @($children.Keys | Where-Object { -not (Get-StackParent -Root $root -Branch $_) })) { $queue.Enqueue($stackRoot) }

    $rebased = 0
    while ($queue.Count -gt 0) {
        $parent = $queue.Dequeue()
        if (-not $children.ContainsKey($parent)) { continue }
        foreach ($child in $children[$parent]) {
            if (Sync-StackBranch -Context $Context -Parent $parent -Branch $child) { $rebased++ }
            $queue.Enqueue($child)
        }
    }
    if ($original -and -not $Context.Options.DryRun) {
        Invoke-GitMutation -Context $Context -Arguments @('switch', $original) -Operation "Returning to '$original'" | Out-Null
    }
    return "$rebased branch(es) rebased"
}

function Invoke-QuickStack {
    param([Parameter(Mandatory)]$Context)
    $values = @($Context.Options.Values)
    if ($values.Count -eq 0) {
        Show-Stack -Context $Context
        $Context.Report.Quiet = $true
        return
    }
    $stepName = 'Stacked branches'
    Enter-Step -Report $Context.Report -Name $stepName
    $detail = if ($values[0] -eq 'sync' -and $values.Count -eq 1) { Sync-Stack -Context $Context }
    else { New-StackedBranch -Context $Context -Name ($values -join '-') }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

# --- the same verb in many repositories ----------------------------------------
function Get-ChildRepositories {
    param([Parameter(Mandatory)][string]$ParentPath)
    return @(Get-ChildItem -LiteralPath $ParentPath -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName '.git') } |
            Select-Object -First $MAX_MULTI_REPOSITORIES)
}

function Invoke-QuickMultiRepository {
    param([Parameter(Mandatory)]$Context)
    $values = @($Context.Options.Values)
    if ($values.Count -eq 0 -or $values[0] -notin $MULTI_REPOSITORY_VERBS) {
        throw (New-ToolException -Message 'mr runs one read-only verb in every repository under this folder.' -Hint "Usage: mr <verb>   with verb one of: $($MULTI_REPOSITORY_VERBS -join ', ')")
    }
    $repositories = @(Get-ChildRepositories -ParentPath (Get-Location).ProviderPath)
    if ($repositories.Count -eq 0) { throw (New-ToolException -Message 'No git repositories found directly under this folder.') }

    $arguments = @($values)
    if ($Context.Options.Account) { $arguments += @('--account', [string]$Context.Options.Account) }
    $shellPath = (Get-Process -Id $PID).Path
    $failed = [System.Collections.Generic.List[string]]::new()

    foreach ($repository in $repositories) {
        Write-Host ''
        Write-Host ("{0} {1}" -f $GLYPH_RULE, $repository.Name) -ForegroundColor Cyan
        Push-Location -LiteralPath $repository.FullName
        try {
            & $shellPath -NoProfile -File $script:ToolEntryPath @arguments
            if ($LASTEXITCODE -ne 0) { $failed.Add($repository.Name) }
        }
        finally { Pop-Location }
    }
    Write-Host ''
    if ($failed.Count -gt 0) {
        throw (New-ToolException -Message "$($failed.Count) of $($repositories.Count) repositories failed." -Details @($failed))
    }
    Write-LogSuccess "$($repositories.Count) repositories done."
}
