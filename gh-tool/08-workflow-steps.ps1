# ----------------------------------------------------------------------------
# Workflow steps
# ----------------------------------------------------------------------------
function Get-GitIdentityArguments {
    param([Parameter(Mandatory)]$Context)

    $account = $Context.Account
    if (-not $account) { return @() }
    $identity = Get-AccountGitIdentity -Account $account
    return @('-c', "user.name=$($identity.Name)", '-c', "user.email=$($identity.Email)")
}

function Get-GitCredentialArguments {
    param([Parameter(Mandatory)]$Context)

    # Only an account PAT authenticates git itself. A legacy .env token keeps using the
    # normal credential helper, so repositories that still ship a .env behave exactly as
    # before. The helper reads $GH_TOKEN from the environment, so the value never reaches a
    # command line, a log line, or the git config.
    if (-not $Context.Token -or $Context.Token.Kind -ne 'account') { return @() }
    if ([string]::IsNullOrWhiteSpace([string]$Context.Token.Value)) { return @() }
    return @(
        '-c', 'credential.helper=',
        '-c', 'credential.helper=!f(){ echo username=x-access-token; echo password=$GH_TOKEN; }; f'
    )
}

function Invoke-GitNetworkMutation {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Arguments,
        [Parameter(Mandatory)][string]$Operation
    )
    $credentials = @(Get-GitCredentialArguments -Context $Context)
    return Invoke-GitMutation -Context $Context -Arguments ($credentials + $Arguments) -Operation $Operation
}

function Resolve-BranchStartPoint {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$From
    )
    $repository = $Context.Repository
    $remote = $repository.RemoteName
    $name = if ($From -like "$remote/*") { $From.Substring($remote.Length + 1) } else { $From }

    # Refresh the remote-tracking refs, otherwise -From main silently branches off a
    # base that is days old and the pull request opens with merge conflicts.
    Invoke-GitNetworkMutation -Context $Context -Arguments @('fetch', $remote, '--prune') -Operation "Fetching from '$remote'" | Out-Null

    # The fetched remote branch wins over a stale local one so 'main' means origin/main.
    foreach ($candidate in @("$remote/$name", $From)) {
        $resolved = Get-GitOutputOrNull -Arguments @('rev-parse', '--verify', '--quiet', "$candidate^{commit}") -WorkingDirectory $repository.Root
        if ($resolved) { return $candidate }
    }

    throw (New-ToolException -Message "'$From' does not name a commit that '$remote' or this repository knows." -Hint 'Use a branch (-From main or -From origin/main), a tag, or a commit hash.')
}

function Invoke-BranchSwitch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Switch branch'
    Enter-Step -Report $Context.Report -Name $stepName

    $branch = $Context.Options.Branch
    $repository = $Context.Repository
    if ($branch -eq $repository.CurrentBranch) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "already on '$branch'"
        return
    }

    $existsLocally = Test-GitRefExists -Ref "refs/heads/$branch" -Root $repository.Root
    $existsOnRemote = Test-GitRefExists -Ref "refs/remotes/$($repository.RemoteName)/$branch" -Root $repository.Root
    $isExistingBranch = $existsLocally -or $existsOnRemote

    if (-not $isExistingBranch -and $Context.Options.From) {
        $startPoint = Resolve-BranchStartPoint -Context $Context -From $Context.Options.From
        Invoke-GitMutation -Context $Context -Arguments @('checkout', '-b', $branch, $startPoint) -Operation "Creating branch '$branch' from '$startPoint'" | Out-Null
        Complete-Step -Context $Context -Name $stepName -Detail "created '$branch' from '$startPoint'"
        return
    }

    $arguments = if ($isExistingBranch) { @('checkout', $branch) } else { @('checkout', '-b', $branch) }

    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Switching to branch '$branch'" | Out-Null
    $action = if ($isExistingBranch) { 'switched to' } else { 'created' }
    $detail = if ($isExistingBranch -and $Context.Options.From) {
        "$action '$branch' (-From ignored, the branch already exists)"
    }
    else { "$action '$branch'" }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

function Get-StageIgnorePatterns {
    param([Parameter(Mandatory)][string]$Root)
    $path = Join-Path $Root $TOOL_IGNORE_FILE_NAME
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return @() }

    $patterns = [System.Collections.Generic.List[string]]::new()
    foreach ($line in [System.IO.File]::ReadAllLines($path)) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }
        $patterns.Add(($trimmed -replace '\\', '/'))
    }
    return @($patterns)
}

function Get-IgnoredStagePaths {
    param([Parameter(Mandatory)]$Context)
    $patterns = @(Get-StageIgnorePatterns -Root $Context.Repository.Root)
    if ($patterns.Count -eq 0) { return @() }

    $matchers = @($patterns | ForEach-Object {
            [System.Management.Automation.WildcardPattern]::new($_, [System.Management.Automation.WildcardOptions]::IgnoreCase)
        })
    $result = Invoke-GitCommand -Arguments @('ls-files', '--modified', '--others', '--exclude-standard') -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation "Listing the changes $TOOL_IGNORE_FILE_NAME applies to"

    return @($result.Output | Where-Object { $_ } | Where-Object {
            $candidate = $_
            @($matchers | Where-Object { $_.IsMatch($candidate) }).Count -gt 0
        })
}

function Invoke-Staging {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Stage changes'
    Enter-Step -Report $Context.Report -Name $stepName

    if ($Context.Options.All) {
        $arguments = @('add', '-A', '--', '.', ":(exclude,glob)**/$ENV_FILE_NAME")
        $detail = "all changes (excluding $ENV_FILE_NAME files)"

        # -All is the flag that sweeps in files nobody meant to commit, so the ignore list
        # is applied here and only here: an explicit -Path always wins.
        $ignored = @(Get-IgnoredStagePaths -Context $Context)
        foreach ($path in $ignored) { $arguments += ":(exclude,literal)$path" }
        if ($ignored.Count -gt 0) {
            $detail += ", $($ignored.Count) skipped by $TOOL_IGNORE_FILE_NAME"
            Write-LogWarning ("Skipped {0} path(s) listed in {1}: {2}" -f $ignored.Count, $TOOL_IGNORE_FILE_NAME, ($ignored -join ', '))
        }
    }
    else {
        $resolvedPaths = @($Context.Options.Path | ForEach-Object { $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($_) })
        $arguments = @('add', '--') + $resolvedPaths
        $detail = "$($resolvedPaths.Count) path(s)"
    }
    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation 'Staging changes' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

function Test-HasStagedChanges {
    param([Parameter(Mandatory)]$Context)
    $result = Invoke-GitCommand -Arguments @('diff', '--cached', '--quiet') -WorkingDirectory $Context.Repository.Root
    if ($result.ExitCode -eq 0) { return $false }
    if ($result.ExitCode -eq 1) { return $true }
    Confirm-GitSucceeded -Result $result -Operation 'Checking staged changes'
}

function Invoke-Commit {
    param([Parameter(Mandatory)]$Context)
    $stepName = if ($Context.Options.Amend) { 'Amend commit' } else { 'Commit' }
    Enter-Step -Report $Context.Report -Name $stepName

    $hasStagedChanges = Test-HasStagedChanges -Context $Context
    if (-not $hasStagedChanges -and -not $Context.Options.DryRun -and -not $Context.Options.Amend) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'nothing staged (use -All or -Path to stage files)'
        return
    }
    $templateMessage = [string]$Context.Options.Message
    if (-not $templateMessage -and $Context.Options.Amend) {
        $templateMessage = [string](Get-GitOutputOrNull -Arguments @('log', '-1', '--format=%B') -WorkingDirectory $Context.Repository.Root)
    }
    Confirm-VersionedCommitTemplate -Message $templateMessage
    Confirm-NoSecretsStaged -Context $Context
    Confirm-NoLargeFilesStaged -Context $Context
    Invoke-PreCommitChecks -Context $Context
    Save-ActionSnapshot -Context $Context -Action $(if ($Context.Options.Amend) { 'amend' } else { 'commit' })
    if ($Context.Options.Amend -and -not $Context.Options.Force) {
        Write-LogWarning 'Amend rewrites the last commit; pushing it needs -Force (--force-with-lease).'
    }

    $arguments = @(Get-GitIdentityArguments -Context $Context) + @('commit')
    if ($Context.Options.Amend) { $arguments += '--amend' }
    if ($Context.Options.Message) { $arguments += @('-m', $Context.Options.Message) }
    elseif ($Context.Options.Amend) { $arguments += '--no-edit' }

    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation 'Committing' | Out-Null
    if ($Context.Options.DryRun) {
        $detail = if ($Context.Options.Message) { "message: $($Context.Options.Message)" } else { 'keeps the existing message' }
        Complete-Step -Context $Context -Name $stepName -Detail $detail
        return
    }
    $Context.CommitHash = Get-GitOutputOrNull -Arguments @('rev-parse', '--short', 'HEAD') -WorkingDirectory $Context.Repository.Root
    Complete-Step -Context $Context -Name $stepName -Detail $Context.CommitHash
}

function Invoke-BranchPush {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Push branch'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $branch = $Context.TargetBranch
    if ($Context.Options.Force -and $branch -eq $repository.DefaultBranch) {
        Write-LogWarning "Force pushing to the default branch '$branch'."
    }

    $upstreamQuery = '{0}@{{u}}' -f $branch
    $hasUpstream = [bool](Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', $upstreamQuery) -WorkingDirectory $repository.Root)
    $arguments = $GIT_NETWORK_OPTIONS + @('push')
    if ($Context.Options.Force) { $arguments += '--force-with-lease' }
    if (-not $hasUpstream) { $arguments += '--set-upstream' }
    $arguments += @($repository.RemoteName, $branch)

    Invoke-GitNetworkMutation -Context $Context -Arguments $arguments -Operation "Pushing '$branch'" | Out-Null
    if (-not $Context.Options.DryRun) {
        Add-ReportLink -Report $Context.Report -Label 'Branch' -Url "$GITHUB_WEB_BASE_URL/$($repository.Owner)/$($repository.Name)/tree/$branch"
    }
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.RemoteName)/$branch"
}

function Invoke-TagCreation {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create tag'
    Enter-Step -Report $Context.Report -Name $stepName

    $tag = $Context.Options.Tag
    if (Test-GitRefExists -Ref "refs/tags/$tag" -Root $Context.Repository.Root) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "'$tag' already exists, reusing it for the release"
        return
    }

    $tagMessage = if ($Context.Options.Message) { $Context.Options.Message } else { "Release $tag" }
    $tagArguments = @(Get-GitIdentityArguments -Context $Context) + @('tag', '-a', $tag, '-m', $tagMessage)
    Invoke-GitMutation -Context $Context -Arguments $tagArguments -Operation "Creating tag '$tag'" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $tag
}

function Invoke-TagPush {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Push tag'
    Enter-Step -Report $Context.Report -Name $stepName

    $tag = $Context.Options.Tag
    $arguments = $GIT_NETWORK_OPTIONS + @('push', $Context.Repository.RemoteName, "refs/tags/$tag")
    Invoke-GitNetworkMutation -Context $Context -Arguments $arguments -Operation "Pushing tag '$tag'" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $tag
}

function Invoke-PullRequestCreation {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create pull request'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $head = $Context.TargetBranch
    $base = $repository.DefaultBranch

    $existingPullRequest = Find-OpenPullRequest -Context $Context
    if ($existingPullRequest) {
        Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $existingPullRequest.html_url
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "#$($existingPullRequest.number) is already open for '$head'"
        if ($Context.Options.AutoMerge) { Invoke-AutoMergeRequest -Context $Context -PullRequestNumber ([int]$existingPullRequest.number) }
        return
    }

    $requestBody = @{
        title = Resolve-PullRequestTitle -Context $Context
        head  = $head
        base  = $base
        body  = Resolve-PullRequestBody -Context $Context
        draft = [bool]$Context.Options.Draft
    }
    if ($Context.Options.Edit -and -not $Context.Options.DryRun) {
        $edited = Edit-PullRequestText -Title $requestBody.title -Body $requestBody.body
        $requestBody.title = $edited.Title
        $requestBody.body = $edited.Body
    }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $requestBody -Operation 'Creating pull request'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail "$head -> $base"

    if ($Context.Options.AutoMerge) {
        $number = if ($response) { [int]$response.number } else { 0 }
        Invoke-AutoMergeRequest -Context $Context -PullRequestNumber $number
    }
}

function Invoke-AutoMergeRequest {
    param(
        [Parameter(Mandatory)]$Context,
        [int]$PullRequestNumber = 0
    )
    $stepName = 'Enable auto-merge'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $target = if ($PullRequestNumber -gt 0) { "$PullRequestNumber" } else { '<number>' }
    $mergeMethod = Get-EffectiveMergeMethod -Options $Context.Options
    $arguments = @('pr', 'merge', $target, '--auto', "--$mergeMethod", '--repo', "$($repository.Owner)/$($repository.Name)")

    if ($Context.Options.DryRun) {
        Write-LogDryRun ('gh ' + ($arguments -join ' '))
        Complete-Step -Context $Context -Name $stepName -Detail 'auto-merge planned'
        return
    }

    $command = Get-Command gh -CommandType Application -ErrorAction SilentlyContinue
    if (-not $command) {
        if ($PullRequestNumber -gt 0 -and $Context.Token -and $Context.Token.Value) {
            try {
                Enable-AutoMergeWithApi -Context $Context -PullRequestNumber $PullRequestNumber -MergeMethod $mergeMethod
                Complete-Step -Context $Context -Name $stepName -Detail "#$PullRequestNumber merges when required checks pass (through the API)"
            }
            catch {
                Write-LogWarning "Auto-merge was not enabled: $($_.Exception.Message)"
                Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail $_.Exception.Message
            }
            return
        }
        Write-LogWarning "GitHub CLI not found. Enable auto-merge manually: gh $($arguments -join ' ')"
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'gh is not installed'
        return
    }

    $previousToken = $env:GH_TOKEN
    $previousPreference = $ErrorActionPreference
    try {
        if ($Context.Token -and $Context.Token.Value) { $env:GH_TOKEN = $Context.Token.Value }
        $ErrorActionPreference = 'Continue'
        Write-LogDebug ('gh ' + ($arguments -join ' '))
        $lines = @(& $command.Source @arguments 2>&1 | ForEach-Object { "$_" })
        $exitCode = $LASTEXITCODE
    }
    finally {
        $env:GH_TOKEN = $previousToken
        $ErrorActionPreference = $previousPreference
    }

    if ($exitCode -ne 0) {
        $detail = @($lines | Where-Object { $_ } | Select-Object -Last $MAX_ERROR_DETAIL_LINES) -join ' '
        if ($detail.Length -gt 240) { $detail = $detail.Substring(0, 240) + '...' }
        Write-LogWarning "Auto-merge was not enabled: $detail"
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail ($detail.Trim())
        return
    }
    Complete-Step -Context $Context -Name $stepName -Detail "#$PullRequestNumber merges when required checks pass"
}

function Find-OpenPullRequest {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.DryRun) { return $null }

    $repository = $Context.Repository
    $headFilter = [uri]::EscapeDataString("$($repository.Owner):$($Context.TargetBranch)")
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls?state=open&head=$headFilter"
    $openPullRequests = @(Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Looking for an existing pull request')
    return $openPullRequests | Select-Object -First 1
}

function Resolve-PullRequestTitle {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    if ($options.PrTitle) { return $options.PrTitle }
    if ($options.DryRun -and $options.Message) { return ($options.Message -split "`r?`n")[0] }

    $subject = Get-GitOutputOrNull -Arguments @('log', '-1', '--pretty=format:%s') -WorkingDirectory $Context.Repository.Root
    if ($subject) { return $subject }
    throw (New-ToolException -Message 'No pull request title available.' -Hint 'The repository has no commits. Pass -PrTitle.')
}

function Resolve-PullRequestBody {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    if ($options.PrBody) { return $options.PrBody }
    if ($options.DryRun -and $options.Message) { return $options.Message }

    $result = Invoke-GitCommand -Arguments @('log', '-1', '--pretty=format:%B') -WorkingDirectory $Context.Repository.Root
    return ($result.Output -join "`n").Trim()
}

function Invoke-IssueCreation {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create issue'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $requestBody = @{ title = $Context.Options.IssueTitle; body = [string]$Context.Options.IssueBody }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues"
    if (-not $Context.Options.DryRun) {
        $existing = @(Invoke-GitHubApi -Method 'Get' -Endpoint "$endpoint?state=open&per_page=100" -Token $Context.Token.Value -Operation 'Checking for an existing issue' | Where-Object { $null -ne $_ -and [string]$_.title -ieq [string]$Context.Options.IssueTitle }) | Select-Object -First 1
        if ($existing) {
            Add-ReportLink -Report $Context.Report -Label 'Issue' -Url ([string](Get-OptionalProperty -InputObject $existing -Name 'html_url'))
            Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "issue #$($existing.number) already has this title"
            return
        }
    }
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $requestBody -Operation 'Creating issue'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Issue' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail $Context.Options.IssueTitle
}

function Invoke-ReleaseCreation {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create release'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $tag = $Context.Options.Tag
    $requestBody = @{ tag_name = $tag; name = $tag; generate_release_notes = $true; draft = $false; prerelease = $false }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/releases"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $requestBody -Operation 'Creating release'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Release' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail $tag
}
