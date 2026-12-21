# ----------------------------------------------------------------------------
# oops: undo the last thing this tool did in a repository
# ----------------------------------------------------------------------------
# Before a risky action the tool records where every local branch pointed, and (for restore)
# a safety copy of the uncommitted work. oops moves the branch back, brings deleted branches
# back, and re-applies discarded changes. It cannot take back a push or a change on GitHub.
$JOURNAL_FILE_NAME = 'gh-tool.journal.json'
$JOURNAL_MAX_ENTRIES = 30
$JOURNALED_ACTIONS = @('undo', 'delbranch', 'cleanup', 'rebase', 'pull', 'revert', 'merge', 'amend', 'stack')

function Get-JournalPath {
    return (Join-Path (Get-ToolDirectory) $JOURNAL_FILE_NAME)
}

function Read-Journal {
    $path = Get-JournalPath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return @() }
    try { return @([System.IO.File]::ReadAllText($path) | ConvertFrom-Json | ForEach-Object { $_ }) }
    catch {
        Write-LogWarning "Ignoring unreadable ${JOURNAL_FILE_NAME}: $($_.Exception.Message)"
        return @()
    }
}

function Save-Journal {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Entries)
    $kept = @($Entries | Select-Object -Last $JOURNAL_MAX_ENTRIES)
    $json = ConvertTo-Json -InputObject $kept -Depth 6
    [System.IO.File]::WriteAllText((Get-JournalPath), $json + [Environment]::NewLine, [System.Text.UTF8Encoding]::new($false))
}

function Get-LocalBranchTips {
    param([Parameter(Mandatory)][string]$Root)
    $tips = [ordered]@{}
    $lines = @((Invoke-GitCommand -Arguments @('for-each-ref', 'refs/heads', '--format=%(refname:short) %(objectname)') -WorkingDirectory $Root).Output)
    foreach ($line in $lines) {
        $parts = ([string]$line).Trim() -split ' '
        if ($parts.Count -eq 2) { $tips[$parts[0]] = $parts[1] }
    }
    return $tips
}

function New-SafetyStashCommit {
    param([Parameter(Mandatory)][string]$Root)
    $result = Invoke-GitCommand -Arguments @('stash', 'create') -WorkingDirectory $Root
    if ($result.ExitCode -ne 0) { return '' }
    return ([string](@($result.Output) | Select-Object -First 1)).Trim()
}

function Save-ActionSnapshot {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Action,
        [switch]$IncludeSafetyStash
    )
    if ($Context.Options.DryRun) { return }
    $root = $Context.Repository.Root
    try {
        $head = Get-GitOutputOrNull -Arguments @('rev-parse', '--verify', '--quiet', 'HEAD') -WorkingDirectory $root
        $entry = [ordered]@{
            time        = [datetime]::UtcNow.ToString('o')
            root        = [string]$root
            action      = $Action
            branch      = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)
            head        = [string]$head
            tips        = Get-LocalBranchTips -Root $root
            safetyStash = if ($IncludeSafetyStash) { New-SafetyStashCommit -Root $root } else { '' }
        }
        Save-Journal -Entries (@(Read-Journal) + [pscustomobject]$entry)
    }
    catch { Write-LogDebug "Undo snapshot not saved: $($_.Exception.Message)" }
}

function Get-RepositoryJournal {
    param([Parameter(Mandatory)][string]$Root)
    return @(Read-Journal | Where-Object { [string]$_.root -eq $Root })
}

function Get-UndoPlan {
    param(
        [Parameter(Mandatory)]$Entry,
        [Parameter(Mandatory)]$Context
    )
    $root = $Context.Repository.Root
    $plan = [System.Collections.Generic.List[object]]::new()
    $currentTips = Get-LocalBranchTips -Root $root
    $currentBranch = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)

    foreach ($property in $Entry.tips.PSObject.Properties) {
        $branch = [string]$property.Name
        $oldTip = [string]$property.Value
        if (-not $currentTips.Contains($branch)) {
            $plan.Add([pscustomobject]@{ Kind = 'recreate'; Branch = $branch; Sha = $oldTip; Text = "bring back branch '$branch' at $($oldTip.Substring(0, 7))" })
        }
    }
    if ($Entry.branch -and $Entry.head -and $currentTips.Contains([string]$Entry.branch) -and $currentTips[[string]$Entry.branch] -ne [string]$Entry.head) {
        if ($currentBranch -ne [string]$Entry.branch) {
            throw (New-ToolException -Message "That action happened on '$($Entry.branch)' and you are on '$currentBranch'." -Hint "Switch first: br $($Entry.branch)")
        }
        $plan.Add([pscustomobject]@{ Kind = 'move'; Branch = $Entry.branch; Sha = [string]$Entry.head; Text = "move '$($Entry.branch)' back to $(([string]$Entry.head).Substring(0, 7)) (your changes stay staged)" })
    }
    if ($Entry.safetyStash) {
        $plan.Add([pscustomobject]@{ Kind = 'stash'; Branch = ''; Sha = [string]$Entry.safetyStash; Text = 'bring back the uncommitted changes that were discarded' })
    }
    return @($plan)
}

function Invoke-UndoPlanStep {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)]$Step
    )
    switch ($Step.Kind) {
        'recreate' { Invoke-GitMutation -Context $Context -Arguments @('branch', $Step.Branch, $Step.Sha) -Operation "Recreating '$($Step.Branch)'" | Out-Null }
        'move' { Invoke-GitMutation -Context $Context -Arguments @('reset', '--soft', $Step.Sha) -Operation "Moving '$($Step.Branch)' back" | Out-Null }
        'stash' { Invoke-GitMutation -Context $Context -Arguments @('stash', 'apply', $Step.Sha) -Operation 'Re-applying discarded changes' | Out-Null }
    }
}

function Show-RepositoryJournal {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Entries)
    Write-Host ''
    if (@($Entries).Count -eq 0) { Write-Host '  Nothing recorded for this repository yet.' -ForegroundColor DarkGray; return }
    $recent = @($Entries | Select-Object -Last 8)
    [array]::Reverse($recent)
    foreach ($entry in $recent) {
        $when = ([datetime]::Parse([string]$entry.time, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind)).ToLocalTime().ToString('yyyy-MM-dd HH:mm')
        Write-Host ('  {0}  {1,-10}{2}' -f $when, $entry.action, $entry.branch)
    }
}

function Invoke-QuickOops {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Undo last action'
    $root = $Context.Repository.Root
    $entries = @(Get-RepositoryJournal -Root $root)

    if ([string](@($Context.Options.Values) | Select-Object -First 1) -eq 'list') {
        Show-RepositoryJournal -Entries $entries
        $Context.Report.Quiet = $true
        return
    }

    Enter-Step -Report $Context.Report -Name $stepName
    if ($entries.Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'nothing to undo in this repository'
        return
    }
    $entry = $entries[-1]
    $plan = @(Get-UndoPlan -Entry $entry -Context $Context)
    if ($plan.Count -eq 0) {
        Save-Journal -Entries @(Read-Journal | Where-Object { $_.time -ne $entry.time -or $_.root -ne $entry.root })
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "'$($entry.action)' left nothing to undo"
        return
    }

    Write-LogInfo "Undoing '$($entry.action)':"
    foreach ($step in $plan) { Write-Host "  - $($step.Text)" }
    Write-Host '  A push or a change already made on GitHub is not undone.' -ForegroundColor DarkGray
    Confirm-DestructiveAction -Options $Context.Options -Description "oops will $((@($plan | ForEach-Object { $_.Text }) -join '; '))."
    foreach ($step in $plan) { Invoke-UndoPlanStep -Context $Context -Step $step }

    if (-not $Context.Options.DryRun) {
        Save-Journal -Entries @(Read-Journal | Where-Object { $_.time -ne $entry.time -or $_.root -ne $entry.root })
    }
    Complete-Step -Context $Context -Name $stepName -Detail "reverted '$($entry.action)'"
}
