# ----------------------------------------------------------------------------
# Headline: the whole run in five lines
# ----------------------------------------------------------------------------
function Invoke-GitHubTool {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $script:GhCacheTtl = if ($Options.CacheTtl) { [int]$Options.CacheTtl } else { 0 }
    try {
        $Report.CurrentStep = 'Validate options'
        Resolve-AutomaticMessage -Options $Options
        Confirm-OptionsAreConsistent -Options $Options
        $Report.CurrentStep = 'Compose commit subject'
        Set-ConventionalCommitMessage -Options $Options
        if ($Options.Action) {
            Invoke-QuickWorkflow -Options $Options -Report $Report
        }
        elseif (Test-AnyAccountActionRequested -Options $Options) {
            # Account management runs outside any repository: it only touches gh-accounts.json.
            Invoke-AccountWorkflow -Options $Options -Report $Report
        }
        elseif (-not [string]::IsNullOrWhiteSpace([string]$Options.RepoCreate)) {
            # Repository creation needs an account token but no pushed history.
            Invoke-RepoCreateWorkflow -Options $Options -Report $Report
        }
        else {
            $context = New-ToolContext -Options $Options -Report $Report
            if ($Options.Status) { Show-RepositoryStatus -Context $context }
            elseif (Test-AnyInspectActionRequested -Options $Options) { Invoke-InspectWorkflow -Context $context }
            elseif (Test-AnyReviewActionRequested -Options $Options) { Invoke-ReviewWorkflow -Context $context }
            else { Invoke-ChangeWorkflow -Context $context }
        }
    }
    catch {
        $Report.ExitCode = 1
        Write-ToolFailure -ErrorRecord $_
        Add-ReportStep -Report $Report -Name $Report.CurrentStep -Outcome 'Failed' -Detail $_.Exception.Message
    }
    finally {
        $stopwatch.Stop()
    }
    Write-ExecutionSummary -Report $Report -Options $Options -Elapsed $stopwatch.Elapsed
}

function Invoke-ChangeWorkflow {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options

    if ($options.Branch) { Invoke-BranchSwitch -Context $Context }
    if ($options.All -or $options.Path.Count -gt 0) { Invoke-Staging -Context $Context }
    if ($options.Message -or $options.Amend) { Invoke-Commit -Context $Context }
    if (Test-ShouldPushBranch -Options $options) { Invoke-BranchPush -Context $Context }
    if ($options.Tag) {
        Invoke-TagCreation -Context $Context
        Invoke-TagPush -Context $Context
    }
    if ($options.Pr) { Invoke-PullRequestCreation -Context $Context }
    if ($options.Issue) { Invoke-IssueCreation -Context $Context }
    if ($options.Release) { Invoke-ReleaseCreation -Context $Context }
}

# Repository creation runs outside the commit workflow: it needs an identity and a token,
# but no pushed history, and it must work before the local repository has a remote.
function Invoke-RepoCreateWorkflow {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )

    Enter-Step -Report $Report -Name 'Validate environment'
    Initialize-ProcessSettings
    Confirm-GitIsInstalled

    $insideWorkTree = Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree')
    $root = if ($insideWorkTree -eq 'true') { Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel') } else { $null }
    $searchRoot = if ($root) { $root } else { (Get-Location).ProviderPath }

    $auth = Resolve-RunAuthentication -Repository ([pscustomobject]@{ Root = $searchRoot }) -RequestedAccount $Options.Account -IsDryRun ([bool]$Options.DryRun)
    $token = if ($auth) {
        [pscustomobject]@{ Value = $auth.Value; Source = $auth.Source; Kind = $auth.Kind }
    }
    else { $null }

    # Same session export as the main workflow, so a later push can use the same identity.
    if ($token -and $token.Kind -eq 'account') {
        $script:PreviousGhToken = $env:GH_TOKEN
        $script:GhTokenTouched = $true
        $env:GH_TOKEN = $token.Value
    }

    $context = [pscustomobject]@{
        Options    = $Options
        Repository = [pscustomobject]@{ Root = $root }
        Token      = $token
        Account    = if ($auth) { $auth.Account } else { $null }
        Report     = $Report
    }

    if ((Test-GitHubApiRequired -Options $Options) -and -not $Options.DryRun) { Confirm-TokenIsAccepted -Context $context }

    $visibility = if ($Options.RepoPublic) { 'public' } else { 'private' }
    $tokenSource = if ($token) { $token.Source } else { 'no token (dry run)' }
    Write-StepResult -Report $Report -Name 'Validate environment' -Outcome 'Success' -Detail "$($Options.RepoCreate) will be $visibility, as $tokenSource"

    Enter-Step -Report $Report -Name 'Create repository'
    $body = @{
        name      = $Options.RepoCreate
        private   = (-not $Options.RepoPublic)
        auto_init = $false
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$Options.RepoDescription)) {
        $body.description = [string]$Options.RepoDescription
    }
    $created = Invoke-GitHubMutation -Context $context -Method 'Post' -Endpoint 'user/repos' -Body $body -Operation 'Creating the repository'

    $cloneUrl = $null
    $detail = [string]$Options.RepoCreate
    if ($created) {
        $cloneUrl = [string](Get-OptionalProperty -InputObject $created -Name 'clone_url')
        $htmlUrl = [string](Get-OptionalProperty -InputObject $created -Name 'html_url')
        $detail = [string](Get-OptionalProperty -InputObject $created -Name 'full_name')
        if ($htmlUrl) { Add-ReportLink -Report $Report -Label 'repository' -Url $htmlUrl }
    }
    elseif ($context.Account) {
        # Dry run: the POST was printed, not sent. The stored login still gives a preview URL.
        $login = [string](Get-OptionalProperty -InputObject $context.Account -Name 'login')
        if ($login) { $cloneUrl = "https://github.com/$login/$($Options.RepoCreate).git" }
    }
    Complete-Step -Context $context -Name 'Create repository' -Detail $detail

    if (-not $cloneUrl) {
        Write-LogWarning 'The repository URL is unknown, so origin was not configured.'
        return
    }
    if (-not $root) {
        Write-LogInfo "Not inside a Git working tree. Clone it with: git clone $cloneUrl"
        return
    }

    Enter-Step -Report $Report -Name 'Configure origin'
    $existingUrl = Get-GitOutputOrNull -Arguments @('config', '--get', 'remote.origin.url') -WorkingDirectory $root
    if ($existingUrl) {
        Write-StepResult -Report $Report -Name 'Configure origin' -Outcome 'Skipped' -Detail "origin already points at $existingUrl"
        return
    }
    Invoke-GitMutation -Context $context -Arguments @('remote', 'add', $DEFAULT_REMOTE_NAME, $cloneUrl) -Operation 'Adding the origin remote' | Out-Null
    Complete-Step -Context $context -Name 'Configure origin' -Detail "origin -> $cloneUrl"
}

# ----------------------------------------------------------------------------
# Option validation
# ----------------------------------------------------------------------------
function Test-AnyWorkflowActionRequested {
    param([Parameter(Mandatory)]$Options)
    return [bool]($Options.Message -or $Options.All -or $Options.Path.Count -gt 0 -or $Options.Branch -or
        $Options.Force -or $Options.Pr -or $Options.Issue -or $Options.Tag -or $Options.Release)
}

function Test-AnyInspectActionRequested {
    param([Parameter(Mandatory)]$Options)
    # -Path is not an action on its own: without -Message it still belongs to the commit
    # workflow's staging rules, and the workflow violations explain that far better.
    return [bool](
        $Options.Sync -or $Options.Checkout -or $Options.Switch -or $Options.Log -or
        $Options.Diff -or $Options.Show -or $Options.CheckIgnore -or $Options.Restore -or
        ($Options.Grep -and -not $Options.Log)
    )
}

function Get-InspectViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()

    $verbs = [System.Collections.Generic.List[string]]::new()
    if ($Options.Checkout) { $verbs.Add('-Checkout') }
    if ($Options.Switch) { $verbs.Add('-Switch') }
    if ($Options.Sync) { $verbs.Add('-Sync') }
    if ($Options.Log) { $verbs.Add('-Log') }
    if ($Options.Diff) { $verbs.Add('-Diff') }
    if ($Options.Show) { $verbs.Add('-Show') }
    if ($Options.CheckIgnore) { $verbs.Add('-CheckIgnore') }
    if ($Options.Restore) { $verbs.Add('-Restore') }
    if ($Options.Grep -and -not $Options.Log) { $verbs.Add('-Grep') }

    if ($verbs.Count -ne 1) {
        $found = if ($verbs.Count -eq 0) { 'none' } else { $verbs -join ', ' }
        $violations.Add("Inspection runs one action at a time; got $found. Choose one of -Checkout, -Switch, -Sync, -Log, -Diff, -Show, -Grep, -CheckIgnore, -Restore.")
        return $violations
    }

    if ($Options.Count -ne 15 -and -not $Options.Log) { $violations.Add('-Count applies to -Log only.') }
    if ($Options.Staged -and -not ($Options.Diff -or $Options.Restore)) { $violations.Add('-Staged requires -Diff (staged changes) or -Restore (unstage).') }
    if ($Options.Stat -and -not ($Options.Diff -or $Options.Show)) { $violations.Add('-Stat requires -Diff or -Show.') }
    if ($Options.Between -and -not $Options.Diff) { $violations.Add('-Between requires -Diff.') }
    if ($Options.Restore -and -not $Options.Staged -and -not $Options.Force) {
        $violations.Add('-Restore throws away uncommitted changes, so it needs -Force to confirm. For the safe version add -Staged to unstage instead.')
    }
    if ($Options.Restore -and $Options.Path.Count -eq 0) { $violations.Add('-Restore needs -Path with the files to restore.') }
    if ($Options.Path.Count -gt 0 -and -not ($Options.Restore -or $Options.Diff -or $Options.Log -or $Options.Grep)) {
        $violations.Add('-Path filters -Diff, -Log, and -Grep, or lists the -Restore targets.')
    }
    foreach ($name in @('Message', 'Type', 'Scope', 'All', 'Branch', 'Pr', 'PrTitle', 'PrBody', 'Draft',
            'AutoMerge', 'Issue', 'IssueTitle', 'IssueBody', 'Tag', 'Release')) {
        if ($Options.$name) {
            $violations.Add("-$name belongs to the commit and pull-request workflow and cannot be combined with an inspection action.")
        }
    }
    return $violations
}

function Test-ShouldPushBranch {
    param([Parameter(Mandatory)]$Options)
    if ($Options.NoPush) { return $false }
    return [bool]($Options.Message -or $Options.All -or $Options.Path.Count -gt 0 -or $Options.Branch -or $Options.Force -or $Options.Pr)
}

function Test-GitHubApiRequired {
    param([Parameter(Mandatory)]$Options)
    return [bool]($Options.Status -or $Options.Pr -or $Options.Issue -or $Options.Release -or
        $Options.RepoCreate -or (Test-AnyReviewActionRequested -Options $Options) -or
        (Test-QuickActionNeedsApi -Options $Options))
}

function Test-AnyReviewActionRequested {
    param([Parameter(Mandatory)]$Options)
    return [bool]($Options.PrStatus -or $Options.Checks -or $Options.Watch -or $Options.Base -or $Options.UpdateBranch)
}

function Get-ReviewViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()

    $verbs = [System.Collections.Generic.List[string]]::new()
    if ($Options.PrStatus) { $verbs.Add('-PrStatus') }
    if ($Options.Checks) { $verbs.Add('-Checks') }
    if ($Options.Watch -and -not $Options.Checks) { $verbs.Add('-Watch') }
    if ($Options.Base) { $verbs.Add('-Base') }
    if ($Options.UpdateBranch) { $verbs.Add('-UpdateBranch') }

    if ($verbs.Count -ne 1) {
        $found = if ($verbs.Count -eq 0) { 'none' } else { $verbs -join ', ' }
        $violations.Add("Pull request review runs one action at a time; got $found. Choose one of -PrStatus, -Checks, -Watch, -Base, -UpdateBranch.")
        return $violations
    }

    if ($Options.Timeout -ne 900 -and -not $Options.Watch) { $violations.Add('-Timeout applies to -Watch only.') }
    if ($Options.Base -and $Options.PrNumber -lt 1) {
        $violations.Add('-Base needs -PrNumber, because the pull request to re-target must be explicit.')
    }
    # Commit-workflow flags cannot reach this point: they live in other parameter sets, so
    # PowerShell itself rejects the combination before validation runs.
    return $violations
}

function Test-AnyAccountActionRequested {
    param([Parameter(Mandatory)]$Options)
    return [bool]($Options.Accounts -or $Options.SetActive -or $Options.TokenFor -or
        $Options.AddAccount -or $Options.RemoveAccount -or $Options.Rename -or $Options.Verify)
}

function Get-AccountViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()

    $actions = [System.Collections.Generic.List[string]]::new()
    if ($Options.SetActive) { $actions.Add('-SetActive') }
    if ($Options.TokenFor) { $actions.Add('-TokenFor') }
    if ($Options.AddAccount) { $actions.Add('-AddAccount') }
    if ($Options.RemoveAccount) { $actions.Add('-RemoveAccount') }
    if ($Options.Rename) { $actions.Add('-rename') }
    if ($Options.Verify) { $actions.Add('-Verify') }

    # Account verbs run the account workflow on their own; -Accounts is only the list verb.
    if ($actions.Count -gt 1) {
        $violations.Add("Account actions run one at a time; got $($actions -join ', '). Choose one of -SetActive, -TokenFor, -AddAccount, -RemoveAccount, -rename, -Verify.")
    }
    # -Account is the identity of a repository run. Renaming is the one account action that
    # can need it, because a rename has to name the entry it starts from.
    if ($Options.Account -and -not $Options.Rename) {
        $violations.Add("-Account names the identity for a repository run; the account actions take their id as their own value: -TokenFor <id>, -SetActive <id>, -RemoveAccount <id>, -rename <old>=<new>.")
    }
    return $violations
}

function Get-OptionViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()

    if ($Options.Action) {
        foreach ($item in (Get-QuickViolations -Options $Options)) { $violations.Add($item) }
        return $violations
    }

    # Account actions run instead of the repository workflow and need no repository, so they
    # get their own rule set and return early.
    if (Test-AnyAccountActionRequested -Options $Options) {
        foreach ($item in (Get-AccountViolations -Options $Options)) { $violations.Add($item) }
        return $violations
    }

    # Repository creation is its own action: it needs a name, not the commit workflow.
    if (-not [string]::IsNullOrWhiteSpace([string]$Options.RepoCreate)) {
        if ($Options.RepoCreate -notmatch '^[A-Za-z0-9._-]{1,100}$') {
            $violations.Add('-RepoCreate takes a repository name of up to 100 characters: letters, digits, ".", "_", and "-".')
        }
        if ($Options.RepoDescription -and $Options.RepoDescription.Length -gt 350) {
            $violations.Add('-RepoDescription is limited to 350 characters (the GitHub limit).')
        }
        return $violations
    }

    # Inspection actions are read-only and share no validation with the commit
    # workflow, so they get their own rule set and return early.
    if (-not $Options.Status -and (Test-AnyInspectActionRequested -Options $Options)) {
        foreach ($item in (Get-InspectViolations -Options $Options)) { $violations.Add($item) }
        return $violations
    }

    if (-not $Options.Status -and (Test-AnyReviewActionRequested -Options $Options)) {
        foreach ($item in (Get-ReviewViolations -Options $Options)) { $violations.Add($item) }
        return $violations
    }

    $stagesFiles = $Options.All -or $Options.Path.Count -gt 0

    if (-not $Options.Status -and -not (Test-AnyWorkflowActionRequested -Options $Options)) {
        $violations.Add('No action requested. Pass at least one of -Message, -Branch, -Pr, -Issue, -Tag, -Release, -Force, -Status, -Accounts, -RepoCreate.')
    }
    if ($Options.All -and $Options.Path.Count -gt 0) { $violations.Add('-All and -Path cannot be combined. Choose one.') }
    if ($stagesFiles -and -not $Options.Message -and -not $Options.Amend) { $violations.Add('-All and -Path stage files, which requires -Message.') }
    if ($Options.Message -and [string]::IsNullOrWhiteSpace($Options.Message)) {
        $violations.Add('-Message cannot be blank.')
    }
    if (($Options.PrTitle -or $Options.PrBody -or $Options.Draft) -and -not $Options.Pr) { $violations.Add('-PrTitle, -PrBody, and -Draft require -Pr.') }
    if (($Options.IssueTitle -or $Options.IssueBody) -and -not $Options.Issue) { $violations.Add('-IssueTitle and -IssueBody require -Issue.') }
    if ($Options.Issue -and [string]::IsNullOrWhiteSpace($Options.IssueTitle)) { $violations.Add('-Issue requires -IssueTitle.') }
    if ($Options.Release -and -not $Options.Tag) { $violations.Add('-Release requires -Tag.') }
    if (($Options.Type -or $Options.Scope) -and -not $Options.Message) { $violations.Add('-Type and -Scope compose the commit subject, which requires -Message.') }
    if ($Options.NoPush -and ($Options.Pr -or $Options.Force)) { $violations.Add('-NoPush keeps the commit local, so it cannot be combined with -Pr or -Force.') }
    if ($Options.AutoMerge -and -not $Options.Pr) { $violations.Add('-AutoMerge requires -Pr.') }
    if ($Options.AutoMerge -and $Options.Draft) { $violations.Add('-AutoMerge cannot be combined with -Draft.') }
    if ($Options.From -and -not $Options.Branch) { $violations.Add('-From sets the base of a new branch, which requires -Branch.') }
    if ($Options.Amend -and -not $Options.Message -and -not $stagesFiles) {
        $violations.Add('-Amend rewrites the last commit, so it needs -Message or files to fold in (-All or -Path).')
    }
    foreach ($check in @(
        @{ Value = $Options.Type; Resolve = 'Resolve-CommitType'; Label = 'type' }
        @{ Value = $Options.Scope; Resolve = 'Resolve-CommitScope'; Label = 'scope' }
    )) {
        if (-not $check.Value) { continue }
        try { & $check.Resolve -Value $check.Value | Out-Null }
        catch { $violations.Add("Invalid commit $($check.Label): $($_.Exception.Message)") }
    }
    return $violations
}

function Confirm-OptionsAreConsistent {
    param([Parameter(Mandatory)]$Options)
    $violations = @(Get-OptionViolations -Options $Options)
    if ($violations.Count -eq 0) { return }

    throw (New-ToolException -Message 'Invalid option combination.' -Hint 'Run "Get-Help .\gh-tool.ps1 -Examples" for usage.' -Details @($violations))
}

# ----------------------------------------------------------------------------
# Conventional commit subject
# ----------------------------------------------------------------------------
function Resolve-CommitType {
    param([Parameter(Mandatory)][string]$Value)

    $token = $Value.Trim().TrimEnd('!').Trim().ToLowerInvariant()
    if (-not $token) {
        throw (New-ToolException -Message 'The commit type is empty.' -Hint "Valid types: $($CONVENTIONAL_COMMIT_TYPES -join ', ').")
    }
    if ($CONVENTIONAL_COMMIT_TYPES -contains $token) { return $token }
    if ($COMMIT_TYPE_SHORTCUTS.Contains($token)) { return [string]$COMMIT_TYPE_SHORTCUTS[$token] }

    $candidates = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
    foreach ($key in $COMMIT_TYPE_SHORTCUTS.Keys) {
        if ($key.StartsWith($token)) { [void]$candidates.Add([string]$COMMIT_TYPE_SHORTCUTS[$key]) }
    }
    foreach ($type in $CONVENTIONAL_COMMIT_TYPES) {
        if ($type.StartsWith($token)) { [void]$candidates.Add($type) }
    }

    if ($candidates.Count -eq 1) { return @($candidates)[0] }
    $validTypes = "Valid types: $($CONVENTIONAL_COMMIT_TYPES -join ', ')."
    if ($candidates.Count -eq 0) {
        throw (New-ToolException -Message "'$Value' is not a commit type." -Hint $validTypes)
    }
    throw (New-ToolException -Message "'$Value' is an ambiguous commit type." -Hint "It matches $($candidates -join ', '). Spell it out. $validTypes")
}

function Resolve-CommitScope {
    param([Parameter(Mandatory)][string]$Value)

    $token = $Value.Trim().Trim('(', ')').Trim().ToLowerInvariant()
    if (-not $token) {
        throw (New-ToolException -Message 'The commit scope is empty.' -Hint 'Pass a scope such as u (ui) or api, or drop -Scope.')
    }
    if ($COMMIT_SCOPE_SHORTCUTS.Contains($token)) { return [string]$COMMIT_SCOPE_SHORTCUTS[$token] }
    if ($token -match $COMMIT_SCOPE_PATTERN) { return $token }
    throw (New-ToolException -Message "'$Value' is not a valid commit scope." -Hint 'Use lowercase letters, digits, dots, dashes, underscores, or slashes: ui, api/v2.')
}

function Set-ConventionalCommitMessage {
    param([Parameter(Mandatory)]$Options)
    if (-not $Options.Message -or [string]::IsNullOrWhiteSpace($Options.Message)) { return }

    $lines = $Options.Message -split "`r?`n"
    $headline = $lines[0]
    $body = if ($lines.Count -gt 1) { ($lines[1..($lines.Count - 1)]) -join "`n" } else { '' }

    $resolvedType = ''
    $resolvedScope = ''
    $isBreaking = $false
    $alreadyConventional = $false
    $subject = $headline.Trim()

    if ($headline -match $CONVENTIONAL_SUBJECT_PATTERN) {
        try {
            $resolvedType = Resolve-CommitType -Value $Matches['type']
            $alreadyConventional = $true
        }
        catch {
            $resolvedType = ''
        }
        if ($alreadyConventional) {
            if ($Matches['scope']) { $resolvedScope = Resolve-CommitScope -Value $Matches['scope'] }
            $isBreaking = [bool]$Matches['breaking']
            $subject = $Matches['subject'].Trim()
        }
    }

    if ($Options.Type) {
        $requestedType = Resolve-CommitType -Value $Options.Type
        if ($alreadyConventional -and $requestedType -ne $resolvedType) {
            throw (New-ToolException -Message "The message starts with '$resolvedType' but -Type resolves to '$requestedType'." -Hint 'Drop -Type, or change it so both agree.')
        }
        $resolvedType = $requestedType
        if ($Options.Type.Trim().EndsWith('!')) { $isBreaking = $true }
    }

    if ($Options.Scope) {
        $requestedScope = Resolve-CommitScope -Value $Options.Scope
        if ($alreadyConventional -and $resolvedScope -and $requestedScope -ne $resolvedScope) {
            throw (New-ToolException -Message "The message scope is '$resolvedScope' but -Scope resolves to '$requestedScope'." -Hint 'Drop -Scope, or change it so both agree.')
        }
        $resolvedScope = $requestedScope
    }

    if (-not $resolvedType -and $Options.AutoType) {
        $resolvedType = Get-InferredCommitType -Message $subject
        if ($resolvedType) { $subject = Remove-RedundantTypeWord -Subject $subject -Type $resolvedType }
    }

    if (-not $resolvedType) {
        if ($Options.Scope) {
            throw (New-ToolException -Message '-Scope needs a commit type.' -Hint 'Pass -Type, or start the message with a conventional prefix such as "feat: ...".')
        }
        return
    }

    $composed = $resolvedType
    if ($resolvedScope) { $composed += "($resolvedScope)" }
    if ($isBreaking) { $composed += '!' }
    $composed += ": $subject"

    $composedMessage = if ($body) { "$composed`n$body" } else { $composed }
    Write-LogDebug "Commit subject: $composed"
    $Options.Message = $composedMessage
}
