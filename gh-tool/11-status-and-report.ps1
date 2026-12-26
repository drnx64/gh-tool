# ----------------------------------------------------------------------------
# Status
# ----------------------------------------------------------------------------
function Show-RepositoryStatus {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Collect status'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $rows = @(
        @{ Label = 'Repository'; Value = "$($repository.Owner)/$($repository.Name)" }
        @{ Label = 'Remote'; Value = $repository.RemoteUrl }
        @{ Label = 'Account'; Value = Get-AccountSummary -Context $Context }
        @{ Label = 'Branch'; Value = "$($repository.DisplayBranch) (default: $($repository.DefaultBranch))" }
        @{ Label = 'Working tree'; Value = Get-WorkingTreeSummary -Repository $repository }
        @{ Label = 'Sync'; Value = Get-SyncSummary -Repository $repository }
    )
    $pullRequests = @(Get-OpenPullRequestsForStatus -Context $Context)

    Write-Host ''
    Write-SectionTitle 'Repository Status'
    foreach ($row in $rows) {
        Write-TreeLine -Text ('{0,-13}{1}' -f $row.Label, $row.Value) -IsLast $false
    }
    Write-PullRequestRows -Context $Context -PullRequests $pullRequests
    Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "$($repository.Owner)/$($repository.Name)"
}

function Get-AccountSummary {
    param([Parameter(Mandatory)]$Context)
    $account = $Context.Account
    $token = $Context.Token

    if ($account -and $token -and $token.Kind -eq 'account') {
        $identity = Get-AccountGitIdentity -Account $account
        return "as @$($account.login) ($($account.id), commits as $($identity.Name) <$($identity.Email)>)"
    }
    if ($account) {
        $source = if ($token) { "legacy token from $($token.Source)" } else { 'no token (dry run)' }
        return "$($account.id) selected but has no PAT; $source"
    }
    if ($token) { return "no account selected; legacy token from $($token.Source)" }
    return 'no account selected, no token (dry run)'
}

function Get-WorkingTreeSummary {
    param([Parameter(Mandatory)]$Repository)
    $result = Invoke-GitCommand -Arguments @('status', '--porcelain=v1') -WorkingDirectory $Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Reading working tree status'

    $stagedCount = 0
    $modifiedCount = 0
    $untrackedCount = 0
    foreach ($line in $result.Output) {
        if ($line.StartsWith('??')) { $untrackedCount++; continue }
        if ($line[0] -ne ' ') { $stagedCount++ }
        if ($line[1] -ne ' ') { $modifiedCount++ }
    }
    if ($stagedCount + $modifiedCount + $untrackedCount -eq 0) { return 'clean' }
    return "$stagedCount staged, $modifiedCount modified, $untrackedCount untracked"
}

function Get-SyncSummary {
    param([Parameter(Mandatory)]$Repository)
    $upstream = Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', '@{u}') -WorkingDirectory $Repository.Root
    if (-not $upstream) { return 'no upstream configured' }

    $counts = Get-GitOutputOrNull -Arguments @('rev-list', '--left-right', '--count', '@{u}...HEAD') -WorkingDirectory $Repository.Root
    $fields = $counts -split '\s+'
    return "ahead $($fields[1]), behind $($fields[0]) of $upstream (as of last fetch)"
}

function Get-OpenPullRequestsForStatus {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.DryRun) { return }
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls?state=open&per_page=$MAX_LISTED_PULL_REQUESTS"
    $response = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Listing open pull requests'
    # An empty result is an empty array that Invoke-RestMethod hands back as a single element,
    # so match on the shape of a pull request instead of trusting the pipeline count.
    return @($response | Where-Object { $null -ne $_ -and $_.PSObject.Properties['number'] })
}

function Write-PullRequestRows {
    param(
        [Parameter(Mandatory)]$Context,
        [AllowNull()][object[]]$PullRequests
    )
    if ($Context.Options.DryRun) {
        Write-TreeLine -Text 'Open PRs     skipped (dry run sends no API requests)' -IsLast $true -Color DarkGray
        return
    }
    $countLabel = if ($PullRequests.Count -ge $MAX_LISTED_PULL_REQUESTS) { "$MAX_LISTED_PULL_REQUESTS+" } else { "$($PullRequests.Count)" }
    Write-TreeLine -Text "Open PRs     $countLabel" -IsLast $true
    foreach ($pullRequest in $PullRequests) {
        $line = '#{0} {1} ({2} -> {3})  {4}' -f $pullRequest.number, $pullRequest.title, $pullRequest.head.ref, $pullRequest.base.ref, $pullRequest.html_url
        Write-Host ($TREE_INDENT + '    ' + $line) -ForegroundColor Gray
    }
}

# ----------------------------------------------------------------------------
# Execution report and summary
# ----------------------------------------------------------------------------
function New-ExecutionReport {
    return [pscustomobject]@{
        Steps       = [System.Collections.Generic.List[object]]::new()
        Links       = [System.Collections.Generic.List[object]]::new()
        CurrentStep = 'Initialize'
        ExitCode    = 0
        Quiet       = $false
    }
}

function Enter-Step {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)][string]$Name
    )
    $Report.CurrentStep = $Name
    Write-LogInfo "$Name..."
}

function Add-ReportStep {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][ValidateSet('Success', 'Skipped', 'Failed', 'Planned')][string]$Outcome,
        [string]$Detail = ''
    )
    $Report.Steps.Add([pscustomobject]@{ Name = $Name; Outcome = $Outcome; Detail = $Detail })
}

function Add-ReportLink {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)][string]$Label,
        [Parameter(Mandatory)][string]$Url
    )
    $Report.Links.Add([pscustomobject]@{ Label = $Label; Url = $Url })
}

function Write-StepResult {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][ValidateSet('Success', 'Skipped', 'Planned')][string]$Outcome,
        [string]$Detail = ''
    )
    Add-ReportStep -Report $Report -Name $Name -Outcome $Outcome -Detail $Detail
    $text = if ($Detail) { "$Name - $Detail" } else { $Name }
    switch ($Outcome) {
        'Success' { Write-LogSuccess $text }
        'Skipped' { Write-LogWarning $text }
        'Planned' { Write-LogDryRun $text }
    }
}

function Complete-Step {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Name,
        [string]$Detail = ''
    )
    $outcome = if ($Context.Options.DryRun) { 'Planned' } else { 'Success' }
    Write-StepResult -Report $Context.Report -Name $Name -Outcome $outcome -Detail $Detail
}

function Get-OutcomeStyle {
    param([Parameter(Mandatory)][string]$Outcome)
    switch ($Outcome) {
        'Success' { return @{ Glyph = $GLYPH_SUCCESS; Color = 'Green' } }
        'Failed'  { return @{ Glyph = $GLYPH_FAILURE; Color = 'Red' } }
        'Skipped' { return @{ Glyph = $GLYPH_WARNING; Color = 'Yellow' } }
        'Planned' { return @{ Glyph = $GLYPH_PLANNED; Color = 'Magenta' } }
    }
}

function Get-OverallResultLabel {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)]$Options
    )
    $outcomes = @($Report.Steps | ForEach-Object { $_.Outcome })
    if ($Report.ExitCode -ne 0) { return @{ Text = 'FAILED'; Color = 'Red' } }
    if ($Options.DryRun) { return @{ Text = 'DRY RUN COMPLETE (nothing was changed)'; Color = 'Magenta' } }
    if ($outcomes -contains 'Skipped') { return @{ Text = 'COMPLETED WITH WARNINGS'; Color = 'Yellow' } }
    return @{ Text = 'SUCCESS'; Color = 'Green' }
}

function Write-ExecutionSummary {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)][timespan]$Elapsed
    )
    if ($script:GhStructuredOutput) {
        Write-GhStructuredResult -Report $Report -Options $Options
        return
    }
    if ($Report.Quiet -and $Report.ExitCode -eq 0) {
        Write-GitHubRateLimitSummary -Compact
        return
    }
    Write-Host ''
    Write-SectionTitle 'Execution Summary'

    $steps = @($Report.Steps)
    for ($index = 0; $index -lt $steps.Count; $index++) {
        $step = $steps[$index]
        $style = Get-OutcomeStyle -Outcome $step.Outcome
        $connector = if ($index -eq $steps.Count - 1) { $GLYPH_LAST } else { $GLYPH_BRANCH }
        Write-Host ($TREE_INDENT + $connector + ' ') -ForegroundColor DarkGray -NoNewline
        Write-Host ("{0} {1,-22}" -f $style.Glyph, $step.Name) -ForegroundColor $style.Color -NoNewline
        Write-Host $step.Detail -ForegroundColor Gray
    }

    $links = @($Report.Links)
    if ($links.Count -gt 0) {
        Write-Host ''
        Write-Host 'Links' -ForegroundColor Cyan
        for ($index = 0; $index -lt $links.Count; $index++) {
            Write-TreeLine -Text ('{0,-13}{1}' -f $links[$index].Label, $links[$index].Url) -IsLast ($index -eq $links.Count - 1) -Color White
        }
    }

    $result = Get-OverallResultLabel -Report $Report -Options $Options
    Write-Host ''
    Write-Host 'Result     ' -NoNewline
    Write-Host $result.Text -ForegroundColor $result.Color
    Write-Host ('Duration   {0:N2}s' -f $Elapsed.TotalSeconds)
    Write-GitHubRateLimitSummary
}
