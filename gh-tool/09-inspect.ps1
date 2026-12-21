# ----------------------------------------------------------------------------
# Inspection (read-only) actions
# ----------------------------------------------------------------------------
function Invoke-InspectWorkflow {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options

    if ($options.Checkout) { Invoke-CheckoutRef -Context $Context }
    elseif ($options.Switch) { Invoke-SwitchRef -Context $Context }
    elseif ($options.Sync) { Invoke-SyncBranch -Context $Context }
    elseif ($options.Log) { Show-CommitLog -Context $Context }
    elseif ($options.Diff) { Show-WorkingDiff -Context $Context }
    elseif ($options.Show) { Show-GitObject -Context $Context }
    elseif ($options.CheckIgnore) { Show-IgnoreMatch -Context $Context }
    elseif ($options.Restore) { Invoke-RestorePaths -Context $Context }
    elseif ($options.Grep) { Show-GrepMatches -Context $Context }
}

function Write-GitOutput {
    param(
        [AllowEmptyCollection()][string[]]$Lines,
        [string]$EmptyMessage = 'No output.'
    )
    $items = @($Lines | Where-Object { $null -ne $_ })
    if ($items.Count -eq 0) {
        Write-Host "  $EmptyMessage" -ForegroundColor DarkGray
        return
    }
    foreach ($line in $items) { Write-Host "  $line" }
}

function Invoke-CheckoutRef {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Check out ref'
    $ref = $Context.Options.Checkout
    Enter-Step -Report $Context.Report -Name $stepName

    Invoke-GitMutation -Context $Context -Arguments @('checkout', $ref) -Operation "Checking out '$ref'" | Out-Null
    $branch = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', '-q', 'HEAD') -WorkingDirectory $Context.Repository.Root
    $detail = if ($branch) { "on '$branch'" } else { 'detached HEAD' }
    Complete-Step -Context $Context -Name $stepName -Detail "$ref ($detail)"
}

function Invoke-SwitchRef {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Switch branch'
    $branch = $Context.Options.Switch
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    if ($branch -eq $repository.CurrentBranch) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "already on '$branch'"
        return
    }

    $existsLocally = Test-GitRefExists -Ref "refs/heads/$branch" -Root $repository.Root
    $existsOnRemote = Test-GitRefExists -Ref "refs/remotes/$($repository.RemoteName)/$branch" -Root $repository.Root
    $arguments = if ($existsLocally -or $existsOnRemote) { @('checkout', $branch) } else { @('checkout', '-b', $branch) }

    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Switching to '$branch'" | Out-Null
    $action = if ($existsLocally -or $existsOnRemote) { 'switched to' } else { 'created' }
    Complete-Step -Context $Context -Name $stepName -Detail "$action '$branch'"
}

function Invoke-SyncBranch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Sync branch'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    if (-not $repository.CurrentBranch) {
        throw (New-ToolException -Message 'HEAD is detached, so there is no branch to sync.' -Hint 'Check out a branch first: .\gh-tool.ps1 -Checkout main')
    }

    $upstream = Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', '--symbolic-full-name', '@{u}') -WorkingDirectory $repository.Root
    Invoke-GitNetworkMutation -Context $Context -Arguments @('fetch', '--prune', '--all') -Operation 'Fetching from every remote' | Out-Null

    if (-not $upstream) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "fetched; '$($repository.CurrentBranch)' has no upstream to fast-forward"
        return
    }

    Invoke-GitNetworkMutation -Context $Context -Arguments @('pull', '--ff-only') -Operation "Fast-forwarding '$($repository.CurrentBranch)'" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.CurrentBranch) up to date with $upstream"
}

function Show-CommitLog {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Show commit log'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $arguments = @('log', '--oneline', '--decorate', "--max-count=$($options.Count)")
    if ($options.Grep) { $arguments += "--grep=$($options.Grep)" }
    if ($options.Path.Count -gt 0) { $arguments += @('--') + $options.Path }

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Reading the commit log'

    Write-Host ''
    foreach ($line in @($result.Output)) {
        $space = $line.IndexOf(' ')
        if ($space -gt 0) {
            Write-Host "  $($line.Substring(0, $space))" -ForegroundColor DarkGray -NoNewline
            Write-Host $line.Substring($space)
        }
        else { Write-Host "  $line" }
    }
    $filter = if ($options.Grep) { " matching '$($options.Grep)'" } else { '' }
    Complete-Step -Context $Context -Name $stepName -Detail "$(@($result.Output).Count) commit(s)$filter"
}

function Resolve-DiffRange {
    param([Parameter(Mandatory)][string]$Value)
    # A bare ref means "what this branch adds on top of it"; a range passes through.
    if ($Value -match '\.\.') { return $Value }
    return "$Value...HEAD"
}

function Show-WorkingDiff {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Show diff'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $arguments = @('diff', '--no-color')
    if ($options.Staged) { $arguments += '--cached' }
    if ($options.Stat) { $arguments += '--stat' }
    if ($options.Between) { $arguments += (Resolve-DiffRange -Value $options.Between) }
    if ($options.Path.Count -gt 0) { $arguments += @('--') + $options.Path }

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Reading the diff'

    Write-Host ''
    Write-GitOutput -Lines $result.Output -EmptyMessage 'No changes.'
    $scope = if ($options.Staged) { 'staged' } elseif ($options.Between) { "vs $($options.Between)" } else { 'working tree' }
    Complete-Step -Context $Context -Name $stepName -Detail "$(@($result.Output).Count) line(s), $scope"
}

function Show-GitObject {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Show object'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $arguments = @('show', '--no-color')
    if ($options.Stat) { $arguments += '--stat' }
    $arguments += $options.Show

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation "Showing '$($options.Show)'"

    Write-Host ''
    Write-GitOutput -Lines $result.Output -EmptyMessage 'Nothing to show.'
    Complete-Step -Context $Context -Name $stepName -Detail $options.Show
}

function Show-IgnoreMatch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Check ignore rules'
    $target = $Context.Options.CheckIgnore
    Enter-Step -Report $Context.Report -Name $stepName

    $result = Invoke-GitCommand -Arguments @('check-ignore', '-v', '--', $target) -WorkingDirectory $Context.Repository.Root
    if ($result.ExitCode -eq 1) {
        Write-Host ''
        Write-LogInfo "'$target' is not ignored by any rule."
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail 'not ignored'
        return
    }
    Confirm-GitSucceeded -Result $result -Operation 'Evaluating ignore rules'

    Write-Host ''
    Write-GitOutput -Lines $result.Output
    Complete-Step -Context $Context -Name $stepName -Detail (@($result.Output)[0])
}

function Show-GrepMatches {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Search tracked files'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $arguments = @('grep', '--line-number', '--no-color', '-e', $options.Grep)
    if ($options.Path.Count -gt 0) { $arguments += @('--') + $options.Path }

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $Context.Repository.Root
    if ($result.ExitCode -eq 1) {
        Write-Host ''
        Write-Host "  No matches for '$($options.Grep)'." -ForegroundColor DarkGray
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail 'no matches'
        return
    }
    Confirm-GitSucceeded -Result $result -Operation 'Searching tracked files'

    Write-Host ''
    Write-GitOutput -Lines $result.Output
    Complete-Step -Context $Context -Name $stepName -Detail "$(@($result.Output).Count) match(es) for '$($options.Grep)'"
}

function Invoke-RestorePaths {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $stepName = if ($options.Staged) { 'Unstage paths' } else { 'Restore paths' }
    Enter-Step -Report $Context.Report -Name $stepName

    if (-not $options.Staged) {
        Confirm-DestructiveAction -Options $options -Description "Restoring $($options.Path.Count) path(s) throws away their uncommitted changes."
    }
    if (-not $options.Staged) { Save-ActionSnapshot -Context $Context -Action 'restore' -IncludeSafetyStash }
    $arguments = if ($options.Staged) { @('restore', '--staged', '--') + $options.Path }
    else { @('restore', '--') + $options.Path }

    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation 'Restoring paths' | Out-Null
    $verb = if ($options.Staged) { 'unstaged' } else { 'restored from HEAD' }
    Complete-Step -Context $Context -Name $stepName -Detail "$($options.Path.Count) path(s) $verb"
}
