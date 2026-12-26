# ----------------------------------------------------------------------------
# Pull request review (read-mostly, GitHub API)
# ----------------------------------------------------------------------------
function Invoke-ReviewWorkflow {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options

    if ($options.PrStatus) { Show-PullRequestStatus -Context $Context }
    elseif ($options.Checks) { Show-PullRequestChecks -Context $Context }
    elseif ($options.Watch) { Wait-ForPullRequestChecks -Context $Context }
    elseif ($options.Base) { Set-PullRequestBase -Context $Context }
    elseif ($options.UpdateBranch) { Update-PullRequestBranch -Context $Context }
}

function Find-PullRequestByBranch {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Branch
    )
    $repository = $Context.Repository
    $headFilter = [uri]::EscapeDataString("$($repository.Owner):$Branch")
    $base = "repos/$($repository.Owner)/$($repository.Name)/pulls"

    # Open first, because that is the pull request worth acting on. The "all" pass keeps
    # -PrStatus useful for the minute after auto-merge has already landed it.
    foreach ($state in @('open', 'all')) {
        $endpoint = "${base}?state=$state&sort=updated&direction=desc&per_page=$MAX_LISTED_PULL_REQUESTS&head=$headFilter"
        $response = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation "Finding the pull request for '$Branch'"
        # An empty result arrives as an empty array, sometimes still wrapped in one element,
        # so match on the shape of a pull request instead of trusting the count.
        $candidates = @($response | Where-Object { $null -ne $_ -and $_.PSObject.Properties['number'] })
        if ($candidates.Count -gt 0) { return [int]$candidates[0].number }
    }
    return 0
}

function Resolve-PullRequestNumber {
    param([Parameter(Mandatory)]$Context)

    if ($Context.Options.PrNumber -gt 0) { return [int]$Context.Options.PrNumber }

    $branch = $Context.TargetBranch
    if (-not $branch) {
        throw (New-ToolException -Message 'HEAD is detached, so the pull request cannot be inferred from a branch.' -Hint 'Pass -PrNumber <n>.')
    }

    $number = Find-PullRequestByBranch -Context $Context -Branch $branch
    if ($number -eq 0) {
        throw (New-ToolException -Message "No pull request has '$branch' as its head, open or merged." -Hint 'Open one with -Pr, or pass -PrNumber <n>.')
    }
    return $number
}

function Get-PullRequestDetails {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][int]$Number
    )
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$Number"
    return Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation "Reading pull request #$Number"
}

function Get-PullRequestCheckRollup {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Sha
    )
    $repository = $Context.Repository
    $prefix = "repos/$($repository.Owner)/$($repository.Name)/commits/$Sha"
    $checks = [System.Collections.Generic.List[object]]::new()

    $runs = Invoke-GitHubApi -Method 'Get' -Endpoint "$prefix/check-runs?per_page=100" -Token $Context.Token.Value -Operation 'Reading check runs'
    foreach ($run in @(Get-OptionalProperty -InputObject $runs -Name 'check_runs' | Where-Object { $null -ne $_ })) {
        # Only "completed" carries a verdict; queued and in_progress are still running.
        $state = if ("$($run.status)" -ne 'completed') {
            'Pending'
        }
        else {
            switch ("$($run.conclusion)") {
                'success' { 'Success' }
                'skipped' { 'Skipped' }
                'neutral' { 'Neutral' }
                'stale' { 'Neutral' }
                default { 'Failed' }
            }
        }
        $checks.Add([pscustomobject]@{ Name = [string]$run.name; State = $state })
    }

    # Commit statuses come from older CI integrations and live on a different endpoint.
    $status = Invoke-GitHubApi -Method 'Get' -Endpoint "$prefix/status" -Token $Context.Token.Value -Operation 'Reading commit statuses'
    foreach ($entry in @(Get-OptionalProperty -InputObject $status -Name 'statuses' | Where-Object { $null -ne $_ })) {
        $state = switch ("$($entry.state)") {
            'success' { 'Success' }
            'pending' { 'Pending' }
            default { 'Failed' }
        }
        $checks.Add([pscustomobject]@{ Name = [string]$entry.context; State = $state })
    }

    return [pscustomobject]@{
        Checks  = $checks
        Total   = $checks.Count
        Passed  = @($checks | Where-Object { $_.State -in @('Success', 'Skipped', 'Neutral') }).Count
        Pending = @($checks | Where-Object { $_.State -eq 'Pending' }).Count
        Failed  = @($checks | Where-Object { $_.State -eq 'Failed' }).Count
    }
}

function Get-PullRequestStateSummary {
    param([Parameter(Mandatory)]$PullRequest)
    $state = if ($PullRequest.merged) { 'merged' } elseif ($PullRequest.draft) { 'open (draft)' } else { [string]$PullRequest.state }
    $autoMerge = Get-OptionalProperty -InputObject $PullRequest -Name 'auto_merge'
    if ($autoMerge -and -not $PullRequest.merged) { $state += ', auto-merge armed' }
    return $state
}

function Get-PullRequestMergeSummary {
    param([Parameter(Mandatory)]$PullRequest)
    if ($PullRequest.merged) { return 'already merged' }

    $mergeable = Get-OptionalProperty -InputObject $PullRequest -Name 'mergeable'
    if ($false -eq $mergeable) { return 'conflicts with the base branch' }

    $state = [string](Get-OptionalProperty -InputObject $PullRequest -Name 'mergeable_state')
    switch ($state) {
        'clean' { return 'no conflicts, nothing blocking' }
        'dirty' { return 'conflicts with the base branch' }
        'blocked' { return 'blocked by required checks or review' }
        'unstable' { return 'checks failing or still running' }
        'behind' { return "behind its base branch (use -UpdateBranch)" }
        'draft' { return 'draft; not yet ready to merge' }
        'unknown' { return 'not computed yet by GitHub' }
        default { if ($state) { return $state } else { return 'not computed yet by GitHub' } }
    }
}

function Write-PullRequestCheckList {
    param([Parameter(Mandatory)]$Rollup)
    if ($Rollup.Total -eq 0) {
        Write-TreeLine -Text 'no checks reported for this commit' -IsLast $true -Color DarkGray
        return
    }
    foreach ($check in $Rollup.Checks) {
        $color = switch ($check.State) {
            'Success' { 'Green' }
            'Pending' { 'Yellow' }
            'Neutral' { 'DarkGray' }
            'Skipped' { 'DarkGray' }
            default { 'Red' }
        }
        Write-Host ($TREE_INDENT + '  ' + ('{0,-9}{1}' -f $check.State.ToLowerInvariant(), $check.Name)) -ForegroundColor $color
    }
}

function Show-PullRequestStatus {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pull request status'
    Enter-Step -Report $Context.Report -Name $stepName

    $number = Resolve-PullRequestNumber -Context $Context
    $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
    $rollup = Get-PullRequestCheckRollup -Context $Context -Sha $pullRequest.head.sha

    $rows = [System.Collections.Generic.List[object]]::new()
    $rows.Add(@{ Label = 'Title'; Value = [string]$pullRequest.title })
    $rows.Add(@{ Label = 'Branch'; Value = "$($pullRequest.head.ref) -> $($pullRequest.base.ref)" })
    $rows.Add(@{ Label = 'State'; Value = Get-PullRequestStateSummary -PullRequest $pullRequest })
    $rows.Add(@{ Label = 'Mergeable'; Value = Get-PullRequestMergeSummary -PullRequest $pullRequest })
    $rows.Add(@{ Label = 'Checks'; Value = "$($rollup.Passed)/$($rollup.Total) green, $($rollup.Pending) running, $($rollup.Failed) failed" })
    $requested = @(Get-OptionalProperty -InputObject $pullRequest -Name 'requested_reviewers' | Where-Object { $null -ne $_ })
    if ($requested.Count -gt 0) {
        $rows.Add(@{ Label = 'Review'; Value = 'waiting on ' + (($requested | ForEach-Object { $_.login }) -join ', ') })
    }
    $rows.Add(@{ Label = 'Changes'; Value = "+$($pullRequest.additions) -$($pullRequest.deletions) in $($pullRequest.changed_files) file(s)" })

    Write-Host ''
    Write-SectionTitle "Pull Request #$number"
    for ($index = 0; $index -lt $rows.Count; $index++) {
        Write-TreeLine -Text ('{0,-12}{1}' -f $rows[$index].Label, $rows[$index].Value) -IsLast ($index -eq $rows.Count - 1)
    }
    Write-PullRequestCheckList -Rollup $rollup

    Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $pullRequest.html_url
    $detail = "#$number $(Get-PullRequestStateSummary -PullRequest $pullRequest); $($rollup.Passed)/$($rollup.Total) checks green"
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

function Wait-ForPullRequestChecks {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Watch checks'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    if ($options.DryRun) {
        Write-LogDryRun "poll pull request checks every $CHECK_POLL_INTERVAL_SECONDS s for up to $($options.Timeout) s"
        if (Get-Command Set-GhResult -ErrorAction SilentlyContinue) {
            $targetNumber = if ($options.PrNumber -gt 0) { $options.PrNumber } else { $null }
            Set-GhResult -Verb 'pr watch' -Data ([ordered]@{ prNumber = $targetNumber; watched = $false; timeout = $options.Timeout }) -Next 'gh-tool pr --checks'
        }
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Planned' -Detail 'would wait for the checks to finish'
        return
    }

    $number = Resolve-PullRequestNumber -Context $Context
    $deadline = (Get-Date).AddSeconds($options.Timeout)

    while ($true) {
        $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
        $rollup = Get-PullRequestCheckRollup -Context $Context -Sha $pullRequest.head.sha
        Write-LogInfo "#$number $($rollup.Passed)/$($rollup.Total) green, $($rollup.Pending) running, $($rollup.Failed) failed"

        if ($rollup.Pending -eq 0 -or $rollup.Failed -gt 0) { break }
        if ((Get-Date) -ge $deadline) {
            throw (New-ToolException -Message "Pull request #$number still has $($rollup.Pending) check(s) running after $($options.Timeout) s." -Hint 'Re-run -Watch with a larger -Timeout, or open the pull request page.')
        }
        Start-Sleep -Seconds $CHECK_POLL_INTERVAL_SECONDS
    }

    if ($rollup.Failed -gt 0) {
        $names = @($rollup.Checks | Where-Object { $_.State -eq 'Failed' } | ForEach-Object { $_.Name }) -join ', '
        $details = @($names -split ', ')
        throw (New-ToolException -Message "Pull request #$number has $($rollup.Failed) failing check(s)." -Hint 'Fix the failures, push, then watch again.' -Details $details)
    }

    Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $pullRequest.html_url
    if (Get-Command Set-GhResult -ErrorAction SilentlyContinue) {
        Set-GhResult -Verb 'pr watch' -Data ([ordered]@{ prNumber = $number; sha = [string]$pullRequest.head.sha; total = $rollup.Total; passed = $rollup.Passed; pending = $rollup.Pending; failed = $rollup.Failed; merged = [bool]$pullRequest.merged }) -Next "gh-tool pr --checks $number"
    }
    if ($rollup.Total -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "#$number reports no checks"
        return
    }
    $state = if ($pullRequest.merged) { 'merged' } else { 'ready to merge' }
    Complete-Step -Context $Context -Name $stepName -Detail "#$number green ($($rollup.Passed) check(s)), $state"
}

function Set-PullRequestBase {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Re-target pull request'
    $target = $Context.Options.Base
    Enter-Step -Report $Context.Report -Name $stepName

    Confirm-RefNameIsValid -Arguments @('check-ref-format', '--branch', $target) -Description "branch name '$target'" -Context $Context

    $number = Resolve-PullRequestNumber -Context $Context
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$number"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint $endpoint -Body @{ base = $target } -Operation "Re-targeting pull request #$number"

    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $response.html_url }
    $actual = if ($response) { [string]$response.base.ref } else { $target }
    Complete-Step -Context $Context -Name $stepName -Detail "#$number now targets '$actual'"
}

function Update-PullRequestBranch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Update PR branch'
    Enter-Step -Report $Context.Report -Name $stepName

    $number = Resolve-PullRequestNumber -Context $Context
    $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$number/update-branch"

    # expected_head_sha makes the request fail instead of clobbering a newer push.
    $body = @{ expected_head_sha = [string]$pullRequest.head.sha }
    Invoke-GitHubMutation -Context $Context -Method 'Put' -Endpoint $endpoint -Body $body -Operation "Updating pull request #$number from its base" | Out-Null

    Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $pullRequest.html_url
    Complete-Step -Context $Context -Name $stepName -Detail "#$number updated from '$($pullRequest.base.ref)'"
}
