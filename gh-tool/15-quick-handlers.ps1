function Invoke-HistorySecretScan {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$StepName)
    $values = @($Context.Options.Values)
    $count = 300
    if ($values.Count -gt 1 -and (Test-IsPositiveInteger $values[1])) { $count = [int]$values[1] }

    $format = '--pretty=format:@@commit %h'
    $log = Invoke-GitCommand -Arguments @('log', '--all', "-n$count", '-p', '-U0', '--no-color', '--no-ext-diff', $format) -WorkingDirectory $Context.Repository.Root
    if ($log.ExitCode -ne 0) {
        Write-StepResult -Report $Context.Report -Name $StepName -Outcome 'Skipped' -Detail 'the repository has no commits yet'
        return
    }

    $findings = [System.Collections.Generic.List[string]]::new()
    $currentCommit = ''
    $chunk = [System.Collections.Generic.List[string]]::new()
    $flush = {
        foreach ($hit in (Find-SecretsInDiff -DiffLines @($chunk))) {
            $findings.Add("$currentCommit  $($hit.File):$($hit.Line)  $($hit.Rule) $($hit.Snippet)".TrimEnd())
        }
        $chunk.Clear()
    }
    foreach ($line in @($log.Output)) {
        if ($line.StartsWith('@@commit ')) {
            & $flush
            $currentCommit = $line.Substring(9)
            continue
        }
        $chunk.Add([string]$line)
    }
    & $flush

    if ($findings.Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $StepName -Outcome 'Success' -Detail "no secrets in the last $count commits of every branch"
        return
    }
    throw (New-ToolException -Message "$($findings.Count) possible secret(s) in the history." -Hint 'Rotate any real token first. Removing it from history needs git filter-repo and a force-push.' -Details @($findings | Select-Object -First 12))
}

function Invoke-QuickScan {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Scan for secrets'
    Enter-Step -Report $Context.Report -Name $stepName

    if ([string](@($Context.Options.Values) | Select-Object -First 1) -eq 'history') {
        Invoke-HistorySecretScan -Context $Context -StepName $stepName
        return
    }

    $staged = @((Invoke-GitCommand -Arguments @('diff', '--cached', '--name-only') -WorkingDirectory $Context.Repository.Root).Output)
    $mode = if ($staged.Count -gt 0) { 'staged' } else { 'worktree' }
    $findings = @(Get-SecretFindings -Context $Context -Mode $mode)
    $scope = if ($mode -eq 'staged') { 'staged changes' } else { 'working tree changes' }

    if ($findings.Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "no secrets found in $scope"
        return
    }
    $details = @($findings | Select-Object -First 12 | ForEach-Object {
            $where = if ($_.Line -gt 0) { "$($_.File):$($_.Line)" } else { $_.File }
            "$where  $($_.Rule) $($_.Snippet)".TrimEnd()
        })
    throw (New-ToolException -Message "$($findings.Count) possible secret(s) in $scope." -Hint 'Remove them before committing, and rotate any real token that was exposed.' -Details $details)
}

# --- history and branches ----------------------------------------------------
function Resolve-ConflictedFiles {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Operation,
        [Parameter(Mandatory)][ValidateSet('mine', 'theirs')][string]$Side,
        [Parameter(Mandatory)][string]$StepName
    )
    $root = $Context.Repository.Root
    $conflicted = @((Invoke-GitCommand -Arguments @('diff', '--name-only', '--diff-filter=U') -WorkingDirectory $root).Output | Where-Object { $_ })
    $named = @($Context.Options.Values | Select-Object -Skip 1)
    $files = @(if ($named.Count -gt 0) { $conflicted | Where-Object { $_ -in $named } } else { $conflicted })
    if ($files.Count -eq 0) { throw (New-ToolException -Message 'No matching conflicted files.' -Hint 'Run cf to list them.') }

    # During a rebase git swaps the sides: "ours" is the branch being rebased onto, "theirs" is your work.
    $isMine = $Side -eq 'mine'
    $gitSide = if ($Operation -eq 'rebase') { if ($isMine) { '--theirs' } else { '--ours' } } else { if ($isMine) { '--ours' } else { '--theirs' } }
    Confirm-DestructiveAction -Options $Context.Options -Description "Keeping $Side for $($files.Count) file(s) discards the other side's changes in them."
    Invoke-GitMutation -Context $Context -Arguments (@('checkout', $gitSide, '--') + $files) -Operation "Keeping $Side" | Out-Null
    Invoke-GitMutation -Context $Context -Arguments (@('add', '--') + $files) -Operation 'Marking resolved' | Out-Null
    Complete-Step -Context $Context -Name $StepName -Detail "kept $Side for $($files.Count) file(s); continue with: git $Operation --continue"
}

function Invoke-QuickConflicts {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Conflicts'
    $root = $Context.Repository.Root
    Enter-Step -Report $Context.Report -Name $stepName

    $gitDirectory = Get-GitOutputOrNull -Arguments @('rev-parse', '--absolute-git-dir') -WorkingDirectory $root
    $operation = $null
    $abortArguments = $null
    if (Test-Path -LiteralPath (Join-Path $gitDirectory 'rebase-merge')) { $operation = 'rebase'; $abortArguments = @('rebase', '--abort') }
    elseif (Test-Path -LiteralPath (Join-Path $gitDirectory 'rebase-apply')) { $operation = 'rebase'; $abortArguments = @('rebase', '--abort') }
    elseif (Test-Path -LiteralPath (Join-Path $gitDirectory 'MERGE_HEAD')) { $operation = 'merge'; $abortArguments = @('merge', '--abort') }
    elseif (Test-Path -LiteralPath (Join-Path $gitDirectory 'CHERRY_PICK_HEAD')) { $operation = 'cherry-pick'; $abortArguments = @('cherry-pick', '--abort') }
    elseif (Test-Path -LiteralPath (Join-Path $gitDirectory 'REVERT_HEAD')) { $operation = 'revert'; $abortArguments = @('revert', '--abort') }

    if (-not $operation) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail 'no merge, rebase, cherry-pick, or revert in progress'
        return
    }

    $resolution = [string](@($Context.Options.Values) | Select-Object -First 1)
    if ($resolution -in @('mine', 'theirs')) {
        Resolve-ConflictedFiles -Context $Context -Operation $operation -Side $resolution -StepName $stepName
        return
    }

    $wantsAbort = [string](@($Context.Options.Values) | Select-Object -First 1) -eq 'abort'
    if ($wantsAbort) {
        Invoke-GitMutation -Context $Context -Arguments $abortArguments -Operation "Aborting the $operation" | Out-Null
        Complete-Step -Context $Context -Name $stepName -Detail "$operation aborted"
        return
    }

    $files = @((Invoke-GitCommand -Arguments @('diff', '--name-only', '--diff-filter=U') -WorkingDirectory $root).Output)
    Write-Host ''
    Write-LogWarning "A $operation is in progress with $($files.Count) conflicted file(s):"
    foreach ($file in $files) { Write-Host "  $file" -ForegroundColor Yellow }
    Write-Host ''
    Write-Host "  Fix the files, then: git add <files> ; git $operation --continue" -ForegroundColor DarkGray
    Write-Host '  Or back out with:   cf abort' -ForegroundColor DarkGray
    Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "$operation paused on $($files.Count) conflicted file(s)"
}

function Invoke-QuickBranches {
    param([Parameter(Mandatory)]$Context)
    $format = '%(HEAD)|%(refname:short)|%(committerdate:relative)|%(upstream:short)|%(upstream:track)|%(subject)'
    $result = Invoke-GitCommand -Arguments @('for-each-ref', '--sort=-committerdate', "--format=$format", 'refs/heads') -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Listing branches'

    Write-Host ''
    foreach ($line in @($result.Output)) {
        $fields = $line -split '\|', 6
        $isCurrent = $fields[0].Trim() -eq '*'
        $upstream = if ($fields[3]) { "$($fields[3]) $($fields[4])".Trim() } else { 'local only' }
        $color = if ($isCurrent) { 'Green' } else { 'Gray' }
        $marker = if ($isCurrent) { '*' } else { ' ' }
        Write-Host ('  {0} {1,-30} {2,-16} {3}' -f $marker, $fields[1], $fields[2], $upstream) -ForegroundColor $color
    }
    Write-Host ''
}

function Invoke-QuickDeleteBranch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Delete branch'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $name = Get-RequiredWord -Words @($options.Values) -Index 0 -Usage 'bd <branch>'
    if ((Get-ProtectedBranchNames -Repository $repository) -contains $name) {
        throw (New-ToolException -Message "'$name' is a protected branch." -Hint 'Protected names come from: cfg protectedBranches')
    }
    if ($name -eq $repository.CurrentBranch) {
        throw (New-ToolException -Message "'$name' is checked out." -Hint 'Switch away first: br - (or br main)')
    }
    $existsLocally = Test-GitRefExists -Ref "refs/heads/$name" -Root $repository.Root
    $existsRemotely = [bool]$repository.RemoteName -and (Test-GitRefExists -Ref "refs/remotes/$($repository.RemoteName)/$name" -Root $repository.Root)
    if (-not $existsLocally -and -not $existsRemotely) {
        throw (New-ToolException -Message "No branch named '$name' locally or on the remote." -Hint 'List branches with: bl')
    }

    $where = @(if ($existsLocally) { 'locally' }; if ($existsRemotely) { "on $($repository.RemoteName)" }) -join ' and '
    Confirm-DestructiveAction -Options $options -Description "Delete branch '$name' ${where}?"

    if ($existsLocally) {
        $flag = if ($options.Yes) { '-D' } else { '-d' }
        if ($options.DryRun) { Write-LogDryRun "git branch $flag $name" }
        else {
            $result = Invoke-GitCommand -Arguments @('branch', $flag, $name) -WorkingDirectory $repository.Root
            if ($result.ExitCode -ne 0) {
                throw (New-ToolException -Message "'$name' has commits that are not merged." -Hint 'Add --yes to delete it anyway.' -Details @($result.Output | Select-Object -Last 3))
            }
        }
    }
    if ($existsRemotely) {
        Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('push', $repository.RemoteName, '--delete', $name)) -Operation "Deleting '$name' on the remote" | Out-Null
    }
    Complete-Step -Context $Context -Name $stepName -Detail "$name deleted $where"
}

function Invoke-QuickCleanup {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Clean branches'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    if ($repository.RemoteName) {
        Invoke-GitNetworkMutation -Context $Context -Arguments @('fetch', $repository.RemoteName, '--prune') -Operation 'Fetching and pruning the remote' | Out-Null
    }

    $protected = @(Get-ProtectedBranchNames -Repository $repository)
    if ($repository.CurrentBranch) { $protected += $repository.CurrentBranch }

    $listed = Invoke-GitCommand -Arguments @('for-each-ref', '--format=%(refname:short)|%(upstream:track)', 'refs/heads') -WorkingDirectory $repository.Root
    Confirm-GitSucceeded -Result $listed -Operation 'Listing branches'
    $goneBranches = @($listed.Output | Where-Object { $_ -match '\|\[gone\]' } | ForEach-Object { ($_ -split '\|')[0] })

    $baseRef = if ($repository.RemoteName -and (Test-GitRefExists -Ref "refs/remotes/$($repository.RemoteName)/$($repository.DefaultBranch)" -Root $repository.Root)) {
        "$($repository.RemoteName)/$($repository.DefaultBranch)"
    }
    else { $repository.DefaultBranch }
    $mergedResult = Invoke-GitCommand -Arguments @('branch', '--format=%(refname:short)', '--merged', $baseRef) -WorkingDirectory $repository.Root
    $mergedBranches = if ($mergedResult.ExitCode -eq 0) { @($mergedResult.Output) } else { @() }

    $candidates = @(@($goneBranches) + @($mergedBranches) | Where-Object { $_ -and $protected -notcontains $_ } | Select-Object -Unique)
    if ($candidates.Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail 'nothing to clean'
        return
    }

    $deleted = 0
    $kept = [System.Collections.Generic.List[string]]::new()
    foreach ($branch in $candidates) {
        if ($options.DryRun) { Write-LogDryRun "git branch -d $branch"; $deleted++; continue }
        $result = Invoke-GitCommand -Arguments @('branch', '-d', $branch) -WorkingDirectory $repository.Root
        if ($result.ExitCode -eq 0) { $deleted++; Write-LogInfo "deleted $branch"; continue }
        if ($goneBranches -contains $branch -and $options.Yes) {
            $forced = Invoke-GitCommand -Arguments @('branch', '-D', $branch) -WorkingDirectory $repository.Root
            if ($forced.ExitCode -eq 0) { $deleted++; Write-LogInfo "force-deleted $branch (its remote branch is gone)"; continue }
        }
        $kept.Add($branch)
    }
    if ($kept.Count -gt 0) {
        Write-LogWarning "Kept (not merged into $baseRef, e.g. squash-merged): $($kept -join ', ')  - add --yes to force-delete the ones whose remote is gone."
    }
    Complete-Step -Context $Context -Name $stepName -Detail "$deleted branch(es) removed, $($kept.Count) kept"
}

function Invoke-QuickUndo {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Undo commit'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $steps = if ($parsed.Number -gt 0) { $parsed.Number } else { 1 }
    $total = [int](Get-GitOutputOrNull -Arguments @('rev-list', '--count', 'HEAD') -WorkingDirectory $repository.Root)
    if ($total -le $steps) {
        throw (New-ToolException -Message "Cannot undo $steps commit(s): the history only has $total." -Hint 'The first commit cannot be undone this way.')
    }

    $subjects = @((Invoke-GitCommand -Arguments @('log', "-$steps", '--pretty=format:%h %s') -WorkingDirectory $repository.Root).Output)
    $upstream = Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', '@{u}') -WorkingDirectory $repository.Root
    $wasPushed = $false
    if ($upstream) {
        $check = Invoke-GitCommand -Arguments @('merge-base', '--is-ancestor', 'HEAD', $upstream) -WorkingDirectory $repository.Root
        $wasPushed = $check.ExitCode -eq 0
    }

    Invoke-GitMutation -Context $Context -Arguments @('reset', '--soft', "HEAD~$steps") -Operation 'Undoing the commit' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$steps commit(s) undone, changes are staged: $($subjects -join ' | ')"
    if ($wasPushed) {
        Write-LogWarning "That commit was already pushed to $upstream. Pushing the rewritten branch needs: am  (or --force)."
    }
}

function Invoke-QuickPush {
    param([Parameter(Mandatory)]$Context)
    $branch = [string]$Context.TargetBranch
    if (-not $branch) {
        throw (New-ToolException -Message 'Cannot push from a detached HEAD.' -Hint 'Check out a branch first (br <name> or ck <branch>), then run push again.')
    }
    Invoke-BranchPush -Context $Context
}

function Invoke-QuickRevert {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Revert commit'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $commit = Get-RequiredWord -Words @($options.Values) -Index 0 -Usage 'rv <commit>'
    $resolved = Get-GitOutputOrNull -Arguments @('rev-parse', '--verify', '--quiet', "$commit^{commit}") -WorkingDirectory $Context.Repository.Root
    if (-not $resolved -and -not $options.DryRun) {
        throw (New-ToolException -Message "'$commit' is not a commit." -Hint 'See recent commits with: lo')
    }
    $arguments = @(Get-GitIdentityArguments -Context $Context) + @('revert', '--no-edit', $commit)
    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Reverting $commit" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $commit

    if (-not $options.NoPush -and $Context.TargetBranch) { Invoke-BranchPush -Context $Context }
}

function Invoke-QuickStash {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Stash changes'
    Enter-Step -Report $Context.Report -Name $stepName

    $text = Join-ShortcutWords -Words @($Context.Options.Values)
    $label = if ($text) { $text } else { 'gh-tool ' + (Get-Date -Format 'yyyy-MM-dd HH:mm') }
    if (-not $Context.Options.DryRun -and @((Invoke-GitCommand -Arguments @('status', '--porcelain=v1') -WorkingDirectory $Context.Repository.Root).Output).Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'nothing to stash'
        return
    }
    Invoke-GitMutation -Context $Context -Arguments @('stash', 'push', '--include-untracked', '-m', $label) -Operation 'Stashing' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $label
}

function Invoke-QuickStashPop {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pop stash'
    Enter-Step -Report $Context.Report -Name $stepName
    if (-not $Context.Options.DryRun -and -not (Get-GitOutputOrNull -Arguments @('stash', 'list') -WorkingDirectory $Context.Repository.Root)) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'there are no stashes'
        return
    }
    Invoke-GitMutation -Context $Context -Arguments @('stash', 'pop') -Operation 'Popping the stash' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail 'latest stash applied and dropped'
}

function Invoke-QuickStashList {
    param([Parameter(Mandatory)]$Context)
    $result = Invoke-GitCommand -Arguments @('stash', 'list') -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Listing stashes'
    Write-Host ''
    Write-GitOutput -Lines $result.Output -EmptyMessage 'No stashes.'
}

function Invoke-QuickPull {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pull'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $upstream = Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', '@{u}') -WorkingDirectory $repository.Root
    if (-not $upstream) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "'$($repository.DisplayBranch)' has no upstream yet (push it first)"
        return
    }
    Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('pull', '--rebase', '--autostash')) -Operation "Pulling $upstream" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.DisplayBranch) rebased on $upstream"
}

function Invoke-QuickRebase {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Rebase'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $baseName = [string](@($options.Values) | Select-Object -First 1)
    if (-not $baseName) { $baseName = $repository.DefaultBranch }
    if ($baseName -eq $repository.CurrentBranch) {
        throw (New-ToolException -Message "You are already on '$baseName'." -Hint 'Switch to the branch you want to rebase first.')
    }

    Invoke-GitNetworkMutation -Context $Context -Arguments @('fetch', $repository.RemoteName, '--prune') -Operation 'Fetching' | Out-Null
    $target = "$($repository.RemoteName)/$baseName"
    if ($options.DryRun) {
        Write-LogDryRun "git rebase --autostash $target"
        Complete-Step -Context $Context -Name $stepName -Detail "onto $target"
        return
    }
    $result = Invoke-GitCommand -Arguments @('rebase', '--autostash', $target) -WorkingDirectory $repository.Root
    if ($result.ExitCode -ne 0) {
        $files = @((Invoke-GitCommand -Arguments @('diff', '--name-only', '--diff-filter=U') -WorkingDirectory $repository.Root).Output)
        $details = @($files | ForEach-Object { "conflict: $_" })
        throw (New-ToolException -Message "The rebase onto $target stopped." -Hint 'Fix the files, git add them, then git rebase --continue. Or back out with: cf abort' -Details $details)
    }
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.DisplayBranch) onto $target"
}

# --- pull requests and issues ------------------------------------------------
function Remove-MergedBranchRemotely {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)]$PullRequest
    )
    $repository = $Context.Repository
    $headRepository = Get-OptionalProperty -InputObject $PullRequest.head -Name 'repo'
    $branch = [string]$PullRequest.head.ref
    if (-not $headRepository -or [string]$headRepository.full_name -ne "$($repository.Owner)/$($repository.Name)") {
        Write-LogDebug 'The pull request comes from a fork, so its branch is left alone.'
        return
    }
    if ((Get-ProtectedBranchNames -Repository $repository) -contains $branch) { return }

    $encodedRef = (($branch -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
    try {
        Invoke-GitHubApi -Method 'Delete' -Endpoint "repos/$($repository.Owner)/$($repository.Name)/git/refs/heads/$encodedRef" -Token $Context.Token.Value -Operation "Deleting '$branch' on GitHub" | Out-Null
        Write-LogInfo "deleted $branch on GitHub"
    }
    catch {
        Write-LogDebug "Remote branch delete: $($_.Exception.Message)"
        Write-LogInfo "$branch was already gone on GitHub"
    }
}

function Complete-MergedBranchLocally {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)]$PullRequest
    )
    $repository = $Context.Repository
    $branch = [string]$PullRequest.head.ref
    $default = $repository.DefaultBranch
    $current = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', '-q', 'HEAD') -WorkingDirectory $repository.Root

    try {
        if ($current -eq $branch) {
            Invoke-GitMutation -Context $Context -Arguments @('checkout', $default) -Operation "Switching to '$default'" | Out-Null
        }
        Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('pull', '--ff-only', '--prune', $repository.RemoteName, $default)) -Operation "Updating '$default'" | Out-Null
    }
    catch {
        Write-LogWarning "Merged on GitHub, but the local cleanup stopped: $($_.Exception.Message)"
        return
    }

    if (-not (Test-GitRefExists -Ref "refs/heads/$branch" -Root $repository.Root)) { return }
    $localTip = Get-GitOutputOrNull -Arguments @('rev-parse', "refs/heads/$branch") -WorkingDirectory $repository.Root
    if ($localTip -ne [string]$PullRequest.head.sha) {
        Write-LogWarning "Local '$branch' has commits that were not part of the pull request, so it was kept."
        return
    }
    Invoke-GitMutation -Context $Context -Arguments @('branch', '-D', $branch) -Operation "Deleting local '$branch'" | Out-Null
    Write-LogInfo "deleted local $branch"
}

function Invoke-QuickMerge {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Merge pull request'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($options.Values)
    if ($parsed.Number -gt 0) { $options.PrNumber = $parsed.Number }
    $method = Get-EffectiveMergeMethod -Options $options

    if ($options.DryRun) {
        Write-LogDryRun "PUT $GITHUB_API_BASE_URL/repos/$($repository.Owner)/$($repository.Name)/pulls/$(Format-TargetNumber $parsed.Number)/merge {merge_method=$method}"
        if (-not $options.KeepBranch) { Write-LogDryRun 'then delete the remote branch, switch to the default branch, pull, delete the local branch' }
        Complete-Step -Context $Context -Name $stepName -Detail "merge method: $method"
        return
    }

    $number = Resolve-PullRequestNumber -Context $Context
    $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
    Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $pullRequest.html_url

    if ($pullRequest.merged) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "#$number is already merged, tidying up"
    }
    else {
        if ("$($pullRequest.state)" -ne 'open') {
            throw (New-ToolException -Message "Pull request #$number is $($pullRequest.state), not open." -Hint 'Reopen it first with: ro')
        }
        if ($pullRequest.draft) {
            throw (New-ToolException -Message "Pull request #$number is a draft." -Hint 'Mark it ready for review on GitHub, then merge.')
        }
        Confirm-PullRequestMergeable -Context $Context -PullRequest $pullRequest -Number $number
        $rollup = Get-PullRequestCheckRollup -Context $Context -Sha $pullRequest.head.sha
        if ($rollup.Failed -gt 0) {
            $failedNames = @($rollup.Checks | Where-Object { $_.State -eq 'Failed' } | ForEach-Object { $_.Name })
            throw (New-ToolException -Message "Pull request #$number has $($rollup.Failed) failing check(s)." -Hint 'Fix them, push, and run wt to wait for green.' -Details $failedNames)
        }
        if ($rollup.Pending -gt 0 -and -not $options.Yes) {
            throw (New-ToolException -Message "Pull request #$number still has $($rollup.Pending) check(s) running." -Hint 'Wait with: wt   (or merge anyway with --yes)')
        }

        $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$number/merge"
        Invoke-GitHubMutation -Context $Context -Method 'Put' -Endpoint $endpoint -Body @{ merge_method = $method; sha = [string]$pullRequest.head.sha } -Operation "Merging pull request #$number" | Out-Null
        Complete-Step -Context $Context -Name $stepName -Detail "#$number merged ($method)"
    }

    if ($options.KeepBranch) { return }
    $cleanupStep = 'Tidy up branches'
    Enter-Step -Report $Context.Report -Name $cleanupStep
    Remove-MergedBranchRemotely -Context $Context -PullRequest $pullRequest
    Complete-MergedBranchLocally -Context $Context -PullRequest $pullRequest
    Complete-Step -Context $Context -Name $cleanupStep -Detail "back on '$($repository.DefaultBranch)'"
}

function Invoke-QuickComment {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Comment'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $text = Join-ShortcutWords -Words $parsed.Rest
    if (-not $text) { throw (New-ToolException -Message 'co needs the comment text.' -Hint 'Usage: co [number] looks good, merging') }

    $number = Resolve-QuickTargetNumber -Context $Context -Number $parsed.Number
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues/$(Format-TargetNumber $number)/comments"
    if (-not $Context.Options.DryRun) {
        $existingComment = @(Invoke-GitHubApi -Method 'Get' -Endpoint "$endpoint?per_page=100" -Token $Context.Token.Value -Operation 'Checking for an existing comment' | Where-Object { $null -ne $_ -and [string]$_.body -eq $text }) | Select-Object -First 1
        if ($existingComment) {
            if ($existingComment.html_url) { Add-ReportLink -Report $Context.Report -Label 'Comment' -Url ([string]$existingComment.html_url) }
            Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "same comment already exists on #$(Format-TargetNumber $number)"
            return
        }
    }
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{ body = $text } -Operation 'Posting the comment'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Comment' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail "on #$(Format-TargetNumber $number)"
}

function Set-QuickItemState {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][ValidateSet('open', 'closed')][string]$State
    )
    $stepName = if ($State -eq 'closed') { 'Close' } else { 'Reopen' }
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $number = Resolve-QuickTargetNumber -Context $Context -Number $parsed.Number
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues/$(Format-TargetNumber $number)"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint $endpoint -Body @{ state = $State } -Operation "Setting #$(Format-TargetNumber $number) to $State"
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Item' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail "#$(Format-TargetNumber $number) is $State"
}

function Invoke-QuickClose { param([Parameter(Mandatory)]$Context) Set-QuickItemState -Context $Context -State 'closed' }
function Invoke-QuickReopen { param([Parameter(Mandatory)]$Context) Set-QuickItemState -Context $Context -State 'open' }

function Invoke-QuickLabel {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Add labels'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $labels = @(($parsed.Rest -join ',') -split '[,\s]+' | Where-Object { $_ } | Select-Object -Unique)
    if ($labels.Count -eq 0) { throw (New-ToolException -Message 'lb needs at least one label.' -Hint 'Usage: lb [number] bug,ui') }

    $number = Resolve-QuickTargetNumber -Context $Context -Number $parsed.Number
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues/$(Format-TargetNumber $number)/labels"
    Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{ labels = [string[]]$labels } -Operation 'Adding labels' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "#$(Format-TargetNumber $number): $($labels -join ', ')"
}

function Invoke-QuickReviewers {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Request reviewers'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $users = @(($parsed.Rest -join ',') -split '[,\s]+' | Where-Object { $_ } | ForEach-Object { $_.TrimStart('@') } | Select-Object -Unique)
    if ($users.Count -eq 0) { throw (New-ToolException -Message 'rr needs at least one GitHub username.' -Hint 'Usage: rr [number] alice bob') }

    $number = Resolve-QuickTargetNumber -Context $Context -Number $parsed.Number
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$(Format-TargetNumber $number)/requested_reviewers"
    Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{ reviewers = [string[]]$users } -Operation 'Requesting reviewers' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "#$(Format-TargetNumber $number): $($users -join ', ')"
}

function Invoke-QuickIssues {
    param([Parameter(Mandatory)]$Context)
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues?state=open&per_page=30"
    $response = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Listing issues'
    $issues = @($response | Where-Object { $null -ne $_ -and $_.PSObject.Properties['number'] -and -not $_.PSObject.Properties['pull_request'] })

    Write-Host ''
    if ($issues.Count -eq 0) { Write-Host '  No open issues.' -ForegroundColor DarkGray; return }
    foreach ($issue in $issues) {
        $labels = @($issue.labels | ForEach-Object { $_.name }) -join ','
        $suffix = if ($labels) { "  [$labels]" } else { '' }
        Write-Host ('  #{0,-5} {1}{2}' -f $issue.number, $issue.title, $suffix)
    }
    Write-Host ''
}

function Get-WorkflowRunsForBranch {
    param([Parameter(Mandatory)]$Context)
    $repository = $Context.Repository
    $base = "repos/$($repository.Owner)/$($repository.Name)/actions/runs?per_page=10"
    $branch = $Context.TargetBranch
    if ($branch) {
        $response = Invoke-GitHubApi -Method 'Get' -Endpoint "$base&branch=$([uri]::EscapeDataString($branch))" -Token $Context.Token.Value -Operation 'Listing workflow runs'
        $runs = @(Get-OptionalProperty -InputObject $response -Name 'workflow_runs' | Where-Object { $null -ne $_ })
        if ($runs.Count -gt 0) { return $runs }
    }
    $response = Invoke-GitHubApi -Method 'Get' -Endpoint $base -Token $Context.Token.Value -Operation 'Listing workflow runs'
    return @(Get-OptionalProperty -InputObject $response -Name 'workflow_runs' | Where-Object { $null -ne $_ })
}

function Invoke-QuickRuns {
    param([Parameter(Mandatory)]$Context)
    $runs = @(Get-WorkflowRunsForBranch -Context $Context)
    Write-Host ''
    if ($runs.Count -eq 0) { Write-Host '  No workflow runs.' -ForegroundColor DarkGray; return }
    foreach ($run in $runs) {
        $outcome = if ($run.conclusion) { [string]$run.conclusion } else { [string]$run.status }
        $color = switch ($outcome) { 'success' { 'Green' } 'failure' { 'Red' } 'in_progress' { 'Yellow' } 'queued' { 'Yellow' } default { 'Gray' } }
        Write-Host ('  {0,-12}{1,-28}{2,-22}{3}' -f $outcome, $run.name, $run.head_branch, $run.id) -ForegroundColor $color
    }
    Write-Host ''
}

function Invoke-QuickRerun {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Re-run workflow'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    if ($Context.Options.DryRun) {
        Write-LogDryRun "POST $GITHUB_API_BASE_URL/repos/$($repository.Owner)/$($repository.Name)/actions/runs/<latest>/rerun-failed-jobs"
        Complete-Step -Context $Context -Name $stepName -Detail 'latest run on this branch'
        return
    }
    $run = Get-WorkflowRunsForBranch -Context $Context | Select-Object -First 1
    if (-not $run) { throw (New-ToolException -Message 'There are no workflow runs to re-run.') }

    if ("$($run.status)" -ne 'completed') {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "run $($run.id) is still $($run.status)"
        return
    }
    $failed = "$($run.conclusion)" -in @('failure', 'timed_out', 'cancelled')
    $suffix = if ($failed) { 'rerun-failed-jobs' } else { 'rerun' }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/actions/runs/$($run.id)/$suffix"
    Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{} -Operation 'Re-running the workflow' | Out-Null
    Add-ReportLink -Report $Context.Report -Label 'Run' -Url ([string]$run.html_url)
    $what = if ($failed) { 'failed jobs' } else { 'all jobs' }
    Complete-Step -Context $Context -Name $stepName -Detail "$($run.name) #$($run.id): $what"
}

function Invoke-QuickPages {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'GitHub Pages'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pages"
    if ($Context.Options.DryRun) {
        Write-LogDryRun "POST $GITHUB_API_BASE_URL/$endpoint {source: $($repository.DefaultBranch) /}"
        Complete-Step -Context $Context -Name $stepName -Detail "branch $($repository.DefaultBranch)"
        return
    }

    $site = $null
    try { $site = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Checking GitHub Pages' }
    catch { Write-LogDebug "Pages lookup: $($_.Exception.Message)" }

    $created = $false
    if (-not $site) {
        $body = @{ source = @{ branch = $repository.DefaultBranch; path = '/' } }
        $site = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $body -Operation 'Enabling GitHub Pages'
        $created = $true
    }
    $url = [string](Get-OptionalProperty -InputObject $site -Name 'html_url')
    if (-not $url) { $url = "https://$($repository.Owner).github.io/$($repository.Name)/" }
    Add-ReportLink -Report $Context.Report -Label 'Site' -Url $url
    $detail = if ($created) { "enabled from $($repository.DefaultBranch); the first build takes a minute" } else { 'already enabled' }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

function Invoke-QuickVisibility {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Change visibility'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $choice = (Get-FirstValueLowercase -Values $options.Values)
    if ($choice -notin @('public', 'private')) {
        throw (New-ToolException -Message 'vs needs public or private.' -Hint 'Usage: vs private')
    }
    if ($choice -eq 'public') {
        Confirm-DestructiveAction -Options $options -Description "Make $($repository.Owner)/$($repository.Name) public? Everyone will be able to read its code and history." -ConfirmationText 'public'
    }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)"
    Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint $endpoint -Body @{ private = ($choice -eq 'private') } -Operation 'Changing visibility' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.Owner)/$($repository.Name) is $choice"
}

# --- repositories ------------------------------------------------------------
function Invoke-QuickInit {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $report = $Context.Report
    $stepName = 'Initialize repository'
    Enter-Step -Report $report -Name $stepName

    $values = @($options.Values)
    $folderName = Split-Path -Leaf (Get-Location).ProviderPath
    $useWizard = ($values.Count -eq 0) -and (Test-CanPromptUser) -and (-not $options.DryRun) -and (-not $options.Yes)
    $wizard = $null
    if ($useWizard) {
        $wizard = Invoke-InitWizard -DefaultName $folderName -DefaultDescription ([string]$options.RepoDescription) -DefaultPublic ([bool]$options.RepoPublic)
        if ($null -eq $wizard) {
            Write-LogWarning 'Cancelled. Nothing was created.'
            Complete-Step -Context $Context -Name $stepName -Detail 'cancelled'
            return
        }
    }

    $rawName = if ($wizard) { $wizard.Name } elseif ($values.Count -gt 0) { [string]$values[0] } else { $folderName }
    $name = ($rawName -replace '[^A-Za-z0-9._-]+', '-').Trim('-')
    if (-not $name -or $name.Length -gt 100) {
        throw (New-ToolException -Message "'$rawName' cannot be used as a repository name." -Hint 'Usage: in my-project   (letters, digits, ., _, -)')
    }
    $requestedTemplates = if ($wizard) { @($wizard.Templates) } else { @($values | Select-Object -Skip 1) }
    $templateNames = @('base') + @(Get-IgnoreRulesForTemplates -Names $requestedTemplates | Where-Object { $_ -ne 'base' })
    $description = if ($wizard) { [string]$wizard.Description } else { [string]$options.RepoDescription }

    $workDirectory = [System.IO.Path]::GetFullPath((Get-Location).ProviderPath)
    $existingRoot = $Context.Repository.Root
    if ($existingRoot) {
        $normalizedRoot = [System.IO.Path]::GetFullPath($existingRoot)
        if (-not $normalizedRoot.TrimEnd('\', '/').Equals($workDirectory.TrimEnd('\', '/'), [System.StringComparison]::OrdinalIgnoreCase)) {
            throw (New-ToolException -Message "This folder is inside another repository ($normalizedRoot)." -Hint 'Run in from that repository root, or from a new empty folder.')
        }
        if (Get-GitOutputOrNull -Arguments @('config', '--get', "remote.$DEFAULT_REMOTE_NAME.url") -WorkingDirectory $existingRoot) {
            throw (New-ToolException -Message 'This repository already has an origin remote.' -Hint 'Use sh or c to publish changes instead.')
        }
    }

    $visibility = if ($wizard) { $wizard.Visibility } elseif ($options.RepoPublic) { 'public' } else { 'private' }
    if ($options.DryRun) {
        if (-not $existingRoot) { Write-LogDryRun 'git init (branch main)' }
        Write-LogDryRun "write README.md and .gitignore ($($templateNames -join ', ')) if missing"
        Write-LogDryRun "POST $GITHUB_API_BASE_URL/user/repos {name=$name, private=$($visibility -eq 'private')}"
        Write-LogDryRun 'git remote add origin <clone url> ; git add -A ; git commit "chore: initial commit" ; git push -u origin main'
        Complete-Step -Context $Context -Name $stepName -Detail "$name ($visibility)"
        return
    }

    # Create the remote first, so a taken name fails before anything local changes.
    $login = Get-AuthenticatedLogin -Context $Context
    $created = $null
    $existing = $null
    try { $existing = Invoke-GitHubApi -Method 'Get' -Endpoint "repos/$login/$name" -Token $Context.Token.Value -Operation 'Checking whether the repository exists' }
    catch { Write-LogDebug "Repository lookup: $($_.Exception.Message)" }
    if ($existing) {
        Write-LogWarning "$login/$name already exists on GitHub, so it will be connected instead of created."
        $created = $existing
    }
    else {
        $body = @{ name = $name; private = ($visibility -eq 'private'); auto_init = $false }
        if ($description) { $body.description = $description }
        $created = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'user/repos' -Body $body -Operation 'Creating the repository'
    }
    $cloneUrl = [string]$created.clone_url
    Add-ReportLink -Report $report -Label 'Repository' -Url ([string]$created.html_url)

    if (-not $existingRoot) {
        Invoke-GitMutation -Context $Context -Arguments @('init') -Operation 'Initializing the repository' | Out-Null
        Invoke-GitMutation -Context $Context -Arguments @('symbolic-ref', 'HEAD', 'refs/heads/main') -Operation 'Naming the branch main' | Out-Null
    }
    $Context.Repository.Root = $workDirectory

    $readmePath = Join-Path $workDirectory 'README.md'
    if (-not (Get-ChildItem -LiteralPath $workDirectory -Filter 'README*' -File -ErrorAction SilentlyContinue)) {
        $readmeText = "# $name`n"
        if ($description) { $readmeText += "`n$description`n" }
        [System.IO.File]::WriteAllText($readmePath, $readmeText, [System.Text.UTF8Encoding]::new($false))
    }
    $null = Add-GitIgnoreRules -Root $workDirectory -TemplateNames $templateNames

    Invoke-GitMutation -Context $Context -Arguments @('remote', 'add', $DEFAULT_REMOTE_NAME, $cloneUrl) -Operation 'Adding origin' | Out-Null
    Invoke-GitMutation -Context $Context -Arguments @('add', '-A', '--', '.', ":(exclude,glob)**/$ENV_FILE_NAME") -Operation 'Staging files' | Out-Null
    Confirm-NoSecretsStaged -Context $Context

    if (Test-HasStagedChanges -Context $Context) {
        $initialMessage = "chore: initial commit`n`nv1.0.0`n`nwhy:`n- start the repository with the selected template"
        $commitArguments = @(Get-GitIdentityArguments -Context $Context) + @('commit', '-m', $initialMessage)
        Invoke-GitMutation -Context $Context -Arguments $commitArguments -Operation 'Making the first commit' | Out-Null
    }
    $branch = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', '-q', 'HEAD') -WorkingDirectory $workDirectory
    if (-not $branch) { $branch = 'main' }
    Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('push', '--set-upstream', $DEFAULT_REMOTE_NAME, $branch)) -Operation "Pushing '$branch'" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$login/$name ($visibility), pushed '$branch'"
}

function Invoke-QuickClone {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Clone'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $values = @($options.Values)
    $reference = Get-RequiredWord -Words $values -Index 0 -Usage 'cn owner/repo [folder]'
    $defaultOwner = if ($Context.Account) { [string](Get-OptionalProperty -InputObject $Context.Account -Name 'login') } else { '' }
    $coordinates = ConvertFrom-RepositoryReference -Text $reference -DefaultOwner $defaultOwner
    $folder = if ($values.Count -gt 1) { [string]$values[1] } else { $coordinates.Name }
    $url = "$GITHUB_WEB_BASE_URL/$($coordinates.Owner)/$($coordinates.Name).git"

    Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('clone', $url, $folder)) -Operation "Cloning $($coordinates.Owner)/$($coordinates.Name)" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$($coordinates.Owner)/$($coordinates.Name) -> $folder"
    if (-not $options.DryRun) { Write-LogInfo "Next: cd $folder" }
}

function Invoke-QuickFork {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Fork'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $reference = [string](@($options.Values) | Select-Object -First 1)
    if ($reference) {
        $coordinates = ConvertFrom-RepositoryReference -Text $reference
    }
    else {
        $repository = Get-RepositoryContext -AllowNoRemote
        if (-not $repository.Owner) {
            throw (New-ToolException -Message 'fk needs a repository to fork.' -Hint 'Usage: fk owner/repo (or run it inside a clone)')
        }
        $coordinates = @{ Owner = $repository.Owner; Name = $repository.Name }
    }
    $endpoint = "repos/$($coordinates.Owner)/$($coordinates.Name)/forks"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{} -Operation 'Forking'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Fork' -Url ([string]$response.html_url) }
    $detail = if ($response) { [string]$response.full_name } else { "$($coordinates.Owner)/$($coordinates.Name)" }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
    if ($response) { Write-LogInfo "GitHub copies the code in the background. Clone it with: cn $($response.full_name)" }
}

function Invoke-QuickRepos {
    param([Parameter(Mandatory)]$Context)
    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $limit = if ($parsed.Number -gt 0) { [Math]::Min($parsed.Number, 100) } else { 30 }
    $endpoint = "user/repos?per_page=$limit&sort=updated&affiliation=owner,collaborator,organization_member"
    $response = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Listing repositories'
    $repositories = @($response | Where-Object { $null -ne $_ -and $_.PSObject.Properties['full_name'] })

    Write-Host ''
    if ($repositories.Count -eq 0) { Write-Host '  No repositories.' -ForegroundColor DarkGray; return }
    foreach ($item in $repositories) {
        $visibility = if ($item.private) { 'private' } else { 'public' }
        $color = if ($item.private) { 'Yellow' } else { 'Gray' }
        $updated = ([string]$item.updated_at).Split('T')[0]
        Write-Host ('  {0,-40}{1,-9}{2}' -f $item.full_name, $visibility, $updated) -ForegroundColor $color
    }
    Write-Host ''
}

function Invoke-QuickRepoDelete {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Delete repository'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $reference = Get-RequiredWord -Words @($options.Values) -Index 0 -Usage 'rd owner/repo'
    $defaultOwner = Get-AuthenticatedLogin -Context $Context
    $coordinates = ConvertFrom-RepositoryReference -Text $reference -DefaultOwner ([string]$defaultOwner)
    $fullName = "$($coordinates.Owner)/$($coordinates.Name)"

    Confirm-DestructiveAction -Options $options -Description "Permanently delete $fullName on GitHub, with all its issues and pull requests?" -ConfirmationText $fullName
    Invoke-GitHubMutation -Context $Context -Method 'Delete' -Endpoint "repos/$fullName" -Body @{} -Operation 'Deleting the repository' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$fullName deleted"
}

function Invoke-QuickGist {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create gist'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $paths = @($options.Values)
    if ($paths.Count -eq 0) { throw (New-ToolException -Message 'gi needs at least one file.' -Hint 'Usage: gi index.html [--public]') }

    $files = @{}
    foreach ($path in $paths) {
        $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($path)
        if (-not (Test-Path -LiteralPath $resolved -PathType Leaf)) {
            throw (New-ToolException -Message "'$path' is not a file." -Hint 'Gists take individual files, not folders.')
        }
        $content = [System.IO.File]::ReadAllText($resolved)
        if ([string]::IsNullOrWhiteSpace($content)) {
            throw (New-ToolException -Message "'$path' is empty, and GitHub rejects empty gist files.")
        }
        $files[(Split-Path -Leaf $resolved)] = @{ content = $content }
    }
    $body = @{ description = (@($files.Keys | Sort-Object) -join ', '); public = [bool]$options.RepoPublic; files = $files }
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'gists' -Body $body -Operation 'Creating the gist'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Gist' -Url ([string]$response.html_url) }
    $visibility = if ($options.RepoPublic) { 'public' } else { 'secret' }
    Complete-Step -Context $Context -Name $stepName -Detail "$($files.Count) file(s), $visibility"
}


function Test-LauncherInstalled {
    $profilePath = if ($PROFILE) { [string]$PROFILE.CurrentUserAllHosts } else { '' }
    if (-not $profilePath -or -not (Test-Path -LiteralPath $profilePath -PathType Leaf)) { return $false }
    return [System.IO.File]::ReadAllText($profilePath).Contains($PROFILE_BLOCK_START)
}

function Request-LauncherInstall {
    param([string]$PlannedAction)
    if ($PlannedAction -eq 'ins') { return }
    if ($env:GH_TOOL_NO_LAUNCHER_PROMPT -eq '1') { return }
    if (-not (Test-CanPromptUser)) { return }
    if ((Get-ToolSetting -Name 'launcherOffered') -eq 'yes') { return }

    $state = Read-ToolState
    $state.settings['launcherOffered'] = 'yes'
    Save-ToolState -State $state
    if (Test-LauncherInstalled) { return }

    Write-Host ''
    Write-Host "  Short command available: install 'g' so you can type  g sh fix login  instead of  .\gh-tool.ps1 sh fix login" -ForegroundColor Cyan
    Write-Host '  It adds one marked block to your PowerShell profile (remove it any time with: ins remove).' -ForegroundColor DarkGray
    $answer = Read-Host '  Install it now? [Y/n]'
    if ($answer.Trim() -match '^(n|no)$') {
        Write-Host '  Skipped. Run "ins" whenever you want it.' -ForegroundColor DarkGray
        return
    }
    & $script:ToolEntryPath ins
    Write-Host '  Open a new PowerShell window, then use: g h' -ForegroundColor Green
}
