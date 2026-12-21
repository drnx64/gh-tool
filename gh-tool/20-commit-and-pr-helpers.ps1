# ----------------------------------------------------------------------------
# Smarter commit messages, pull request text editing, auto-merge without gh, merge guards
# ----------------------------------------------------------------------------
$GENERIC_DIRECTORY_NAMES = @('src', 'lib', 'app', 'apps', 'packages', 'source', 'sources', 'main', 'public', 'assets', 'js', 'css', 'scripts')

function ConvertFrom-PorcelainEntries {
    param([Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Lines)
    $entries = [System.Collections.Generic.List[object]]::new()
    foreach ($line in @($Lines | Where-Object { $_.Length -gt 3 })) {
        $status = $line.Substring(0, 2)
        $path = $line.Substring(3).Trim('"')
        if ($path -match ' -> (.+)$') { $path = $Matches[1].Trim('"') }
        $entries.Add([pscustomobject]@{ Status = $status; Path = ($path -replace '\\', '/') })
    }
    return @($entries)
}

function Get-CommonDirectoryName {
    param([Parameter(Mandatory)][string[]]$Paths)
    $directoryLists = @($Paths | ForEach-Object {
            $parts = @($_ -split '/')
            , @($parts | Select-Object -SkipLast 1)
        })
    if ($directoryLists.Count -eq 0) { return $null }

    $common = @($directoryLists[0])
    foreach ($directories in $directoryLists) {
        $length = 0
        while ($length -lt $common.Count -and $length -lt @($directories).Count -and $common[$length] -eq @($directories)[$length]) { $length++ }
        $common = @($common | Select-Object -First $length)
    }
    $meaningful = @($common | Where-Object { $_ -and $_ -notin $GENERIC_DIRECTORY_NAMES })
    if ($meaningful.Count -eq 0) { return $null }
    return [string]$meaningful[-1]
}

function Get-ChangeVerb {
    param([Parameter(Mandatory)][object[]]$Entries)
    $added = @($Entries | Where-Object { $_.Status -eq '??' -or $_.Status.Contains('A') }).Count
    $removed = @($Entries | Where-Object { $_.Status.Contains('D') }).Count
    if ($added -eq $Entries.Count) { return 'add' }
    if ($removed -eq $Entries.Count) { return 'remove' }
    return 'update'
}

function Get-SuggestedCommitMessage {
    param([Parameter(Mandatory)][object[]]$Entries)
    $verb = Get-ChangeVerb -Entries $Entries
    $paths = @($Entries | ForEach-Object { $_.Path })
    $directory = Get-CommonDirectoryName -Paths $paths
    $scope = if ($directory -and $directory.ToLowerInvariant() -match $COMMIT_SCOPE_PATTERN) { $directory.ToLowerInvariant() } else { $null }

    if ($Entries.Count -eq 1) {
        $stem = [System.IO.Path]::GetFileNameWithoutExtension($paths[0])
        if (-not $stem) { $stem = Split-Path -Leaf $paths[0] }
        return [pscustomobject]@{ Message = "$verb $stem"; Scope = $scope }
    }
    $subject = if ($directory) { "$verb $directory files" } else { "$verb $($Entries.Count) files" }
    return [pscustomobject]@{ Message = $subject; Scope = $scope }
}

# --- pull request text -----------------------------------------------------------
function Edit-PullRequestText {
    param(
        [Parameter(Mandatory)][string]$Title,
        [AllowEmptyString()][string]$Body = ''
    )
    if (-not (Test-CanPromptUser)) { return [pscustomobject]@{ Title = $Title; Body = $Body } }
    Write-Host ''
    Write-Host '  Pull request' -ForegroundColor Cyan
    Write-Host "  Title: $Title"
    $bodyPreview = (($Body -split "`r?`n") | Select-Object -First 4) -join "`n         "
    Write-Host "  Body:  $bodyPreview"
    $newTitle = Read-Host '  New title (Enter keeps it)'
    $newBody = Read-Host '  New body (Enter keeps it)'
    return [pscustomobject]@{
        Title = if ([string]::IsNullOrWhiteSpace($newTitle)) { $Title } else { $newTitle.Trim() }
        Body  = if ([string]::IsNullOrWhiteSpace($newBody)) { $Body } else { $newBody.Trim() }
    }
}

# --- auto-merge through GraphQL when the gh CLI is not installed --------------------
function Enable-AutoMergeWithApi {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][int]$PullRequestNumber,
        [Parameter(Mandatory)][string]$MergeMethod
    )
    $repository = $Context.Repository
    $pullRequest = Invoke-GitHubApi -Method 'Get' -Endpoint "repos/$($repository.Owner)/$($repository.Name)/pulls/$PullRequestNumber" -Token $Context.Token.Value -Operation 'Reading the pull request'
    $nodeId = [string](Get-OptionalProperty -InputObject $pullRequest -Name 'node_id')
    if (-not $nodeId) { throw (New-ToolException -Message 'GitHub did not return the pull request id.') }

    $query = 'mutation($id: ID!, $method: PullRequestMergeMethod!) { enablePullRequestAutoMerge(input: {pullRequestId: $id, mergeMethod: $method}) { pullRequest { number } } }'
    $body = @{ query = $query; variables = @{ id = $nodeId; method = $MergeMethod.ToUpperInvariant() } }
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'graphql' -Body $body -Operation 'Enabling auto-merge'
    $errors = if ($response) { Get-OptionalProperty -InputObject $response -Name 'errors' } else { $null }
    if ($errors) {
        $message = [string](@($errors | ForEach-Object { $_.message }) -join '; ')
        throw (New-ToolException -Message "GitHub refused auto-merge: $message" -Hint 'The repository needs auto-merge enabled in its settings and a branch protection rule with required checks.')
    }
}

# --- merge guards ---------------------------------------------------------------------
function Get-BlockingReviewers {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][int]$Number)
    $repository = $Context.Repository
    $reviews = @(Invoke-GitHubApi -Method 'Get' -Endpoint "repos/$($repository.Owner)/$($repository.Name)/pulls/$Number/reviews" -Token $Context.Token.Value -Operation 'Reading reviews')
    $latestByReviewer = @{}
    foreach ($review in $reviews) {
        $state = [string](Get-OptionalProperty -InputObject $review -Name 'state')
        if ($state -in @('COMMENTED', 'PENDING', '')) { continue }
        $user = Get-OptionalProperty -InputObject $review -Name 'user'
        $login = if ($user) { [string](Get-OptionalProperty -InputObject $user -Name 'login') } else { '' }
        if ($login) { $latestByReviewer[$login] = $state }
    }
    return @($latestByReviewer.Keys | Where-Object { $latestByReviewer[$_] -eq 'CHANGES_REQUESTED' })
}

function Confirm-PullRequestMergeable {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)]$PullRequest, [Parameter(Mandatory)][int]$Number)
    $mergeableState = [string](Get-OptionalProperty -InputObject $PullRequest -Name 'mergeable_state')
    if ($mergeableState -eq 'dirty') {
        throw (New-ToolException -Message "Pull request #$Number has merge conflicts." -Hint 'Update the branch (ub) or rebase (rb), fix the conflicts, push, and try again.')
    }
    $blockers = @(Get-BlockingReviewers -Context $Context -Number $Number)
    if ($blockers.Count -gt 0) {
        throw (New-ToolException -Message "Pull request #$Number has requested changes from: $($blockers -join ', ')." -Hint 'Address the review, ask for another look, then merge.')
    }
}

function Get-FirstValueLowercase {
    param([AllowNull()]$Values)
    $given = @($Values | Where-Object { $_ })
    if ($given.Count -eq 0) { return '' }
    return ([string]$given[0]).ToLowerInvariant()
}
