# ----------------------------------------------------------------------------
# Context: environment, repository, token
# ----------------------------------------------------------------------------
function New-ToolContext {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    Enter-Step -Report $Report -Name 'Validate environment'
    Initialize-ProcessSettings
    Confirm-GitIsInstalled

    $allowNoRemote = (Test-QuickActionIsLocal -Options $Options) -or
        ((Test-AnyInspectActionRequested -Options $Options) -and -not $Options.Status -and -not $Options.Sync)
    $repository = Get-RepositoryContext -AllowNoRemote:$allowNoRemote
    Resolve-AutomaticBranch -Options $Options -Repository $repository
    $requestedAccount = Resolve-RequestedAccountId -Options $Options -Repository $repository
    $auth = Resolve-RunAuthentication -Repository $repository -RequestedAccount $requestedAccount -IsDryRun ([bool]$Options.DryRun) -TokenRequired (Test-GitHubApiRequired -Options $Options)
    $token = if ($auth) {
        [pscustomobject]@{ Value = $auth.Value; Source = $auth.Source; Kind = $auth.Kind }
    }
    else { $null }

    # Account tokens drive the one-off git credential helper, so the value has to be reachable
    # from inside git without ever appearing on a command line. The session value is restored
    # when the run finishes.
    if ($token -and $token.Kind -eq 'account') {
        $script:PreviousGhToken = $env:GH_TOKEN
        $script:GhTokenTouched = $true
        $env:GH_TOKEN = $token.Value
    }

    $targetBranch = if ($Options.Branch) { $Options.Branch } else { $repository.CurrentBranch }
    $context = [pscustomobject]@{
        Options      = $Options
        Repository   = $repository
        Token        = $token
        Account      = if ($auth) { $auth.Account } else { $null }
        Report       = $Report
        TargetBranch = $targetBranch
        CommitHash   = $null
    }

    if (-not $Options.Action -and -not $Options.Status -and -not (Test-AnyInspectActionRequested -Options $Options) -and
        -not (Test-AnyReviewActionRequested -Options $Options)) {
        Confirm-WorkflowPreconditions -Context $context
    }
    if ((Test-GitHubApiRequired -Options $Options) -and -not $Options.DryRun) { Confirm-TokenIsAccepted -Context $context }

    $tokenSource = if ($token) { $token.Source }
    elseif ($Options.DryRun -and (Test-GitHubApiRequired -Options $Options)) { 'no token (dry run)' }
    else { 'no token (not needed)' }
    $repositoryLabel = if ($repository.Owner) { "$($repository.Owner)/$($repository.Name)" } else { Split-Path -Leaf $repository.Root }
    $detail = "$repositoryLabel @ $($repository.DisplayBranch), as $($tokenSource)"
    Write-StepResult -Report $Report -Name 'Validate environment' -Outcome 'Success' -Detail $detail
    return $context
}

function Restore-SessionEnvironment {
    if (-not $script:GhTokenTouched) { return }
    if ($null -eq $script:PreviousGhToken -or -not $script:PreviousGhToken) {
        Remove-Item -LiteralPath Env:GH_TOKEN -ErrorAction SilentlyContinue
    }
    else { $env:GH_TOKEN = $script:PreviousGhToken }
    $script:GhTokenTouched = $false
}

function Initialize-ProcessSettings {
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
    $env:GIT_TERMINAL_PROMPT = '0'
    try { [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false) }
    catch { Write-LogDebug "Console encoding unchanged: $($_.Exception.Message)" }
}

function Confirm-GitIsInstalled {
    if (Get-Command git -ErrorAction SilentlyContinue) {
        Write-LogDebug (Get-GitOutputOrNull -Arguments @('--version'))
        return
    }
    throw (New-ToolException -Message 'Git is not installed or not on PATH.' -Hint 'Install from https://git-scm.com/downloads (Windows: winget install --id Git.Git -e), then reopen the terminal.')
}

function Get-RepositoryContext {
    param([switch]$AllowNoRemote)
    $insideWorkTree = Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree')
    if ($insideWorkTree -ne 'true') {
        throw (New-ToolException -Message 'The current directory is not inside a Git working tree.' -Hint 'Change into a repository folder, or create one with "git init".')
    }

    $root = Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel')
    $remoteName = $DEFAULT_REMOTE_NAME
    $remoteUrl = ''
    $coordinates = @{ Owner = $null; Name = $null }
    $hasRemote = $true
    try {
        $remoteName = Get-RemoteName -Root $root
        $remoteUrl = Get-GitOutputOrNull -Arguments @('config', '--get', "remote.$remoteName.url") -WorkingDirectory $root
        $coordinates = ConvertFrom-GitHubRemoteUrl -Url $remoteUrl
    }
    catch {
        if (-not $AllowNoRemote) { throw }
        $hasRemote = $false
        Write-LogDebug "Continuing without a GitHub remote: $($_.Exception.Message)"
    }
    $currentBranch = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', '-q', 'HEAD') -WorkingDirectory $root
    $displayBranch = if ($currentBranch) { $currentBranch } else { 'HEAD (detached)' }

    return [pscustomobject]@{
        Root          = $root
        Owner         = $coordinates.Owner
        Name          = $coordinates.Name
        RemoteName    = $remoteName
        RemoteUrl     = $remoteUrl
        CurrentBranch = $currentBranch
        DisplayBranch = $displayBranch
        DefaultBranch = if ($hasRemote) { Get-DefaultBranchName -Root $root -RemoteName $remoteName -CacheKey ('{0}/{1}' -f $coordinates.Owner, $coordinates.Name).ToLowerInvariant() }
        elseif ($currentBranch) { $currentBranch }
        else { $FALLBACK_DEFAULT_BRANCH }
    }
}

function Get-RemoteName {
    param([Parameter(Mandatory)][string]$Root)
    $result = Invoke-GitCommand -Arguments @('remote') -WorkingDirectory $Root
    Confirm-GitSucceeded -Result $result -Operation 'Listing remotes'

    if ($result.Output -contains $DEFAULT_REMOTE_NAME) { return $DEFAULT_REMOTE_NAME }
    if ($result.Output.Count -eq 1) { return $result.Output[0] }
    throw (New-ToolException -Message "No remote named '$DEFAULT_REMOTE_NAME' is configured." -Hint "Add one: git remote add $DEFAULT_REMOTE_NAME https://github.com/OWNER/REPO.git")
}

function ConvertFrom-GitHubRemoteUrl {
    param([Parameter(Mandatory)][string]$Url)
    $pattern = '^(?:https?://(?:[^@/]+@)?|ssh://(?:[^@/]+@)?|git@)github\.com[:/]+(?<owner>[^/]+)/(?<repo>[^/]+?)(?:\.git)?/?$'
    $match = [regex]::Match($Url, $pattern)
    if (-not $match.Success) {
        throw (New-ToolException -Message "The remote URL is not a github.com repository: $Url" -Hint 'This tool supports github.com HTTPS and SSH remotes.')
    }
    return @{ Owner = $match.Groups['owner'].Value; Name = $match.Groups['repo'].Value }
}

function Get-DefaultBranchName {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$RemoteName,
        [string]$CacheKey = ''
    )
    $symbolicHead = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', "refs/remotes/$RemoteName/HEAD") -WorkingDirectory $Root
    if ($symbolicHead) { return $symbolicHead -replace ('^' + [regex]::Escape($RemoteName) + '/'), '' }

    $cachedBranch = Get-CachedDefaultBranch -CacheKey $CacheKey
    if ($cachedBranch) { return $cachedBranch }

    $probe = Invoke-GitCommand -Arguments ($GIT_REMOTE_PROBE_OPTIONS + @('ls-remote', '--symref', $RemoteName, 'HEAD')) -WorkingDirectory $Root
    $match = [regex]::Match(($probe.Output -join "`n"), 'ref:\s+refs/heads/(?<branch>\S+)\s+HEAD')
    if ($probe.ExitCode -eq 0 -and $match.Success) {
        Save-CachedDefaultBranch -CacheKey $CacheKey -Branch $match.Groups['branch'].Value
        return $match.Groups['branch'].Value
    }

    Write-LogWarning "Default branch could not be detected. Assuming '$FALLBACK_DEFAULT_BRANCH'."
    return $FALLBACK_DEFAULT_BRANCH
}

function Get-CachedDefaultBranch {
    param([string]$CacheKey)
    if (-not $CacheKey) { return $null }
    $state = Read-ToolState
    if (-not $state.branchCache.ContainsKey($CacheKey)) { return $null }
    $parts = ([string]$state.branchCache[$CacheKey]) -split '\|'
    if ($parts.Count -ne 2) { return $null }
    $savedAt = [datetime]::MinValue
    $isParsed = [datetime]::TryParse($parts[1], [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind, [ref]$savedAt)
    if (-not $isParsed -or ([datetime]::UtcNow - $savedAt.ToUniversalTime()).TotalDays -gt $DEFAULT_BRANCH_CACHE_DAYS) { return $null }
    return $parts[0]
}

function Save-CachedDefaultBranch {
    param([string]$CacheKey, [Parameter(Mandatory)][string]$Branch)
    if (-not $CacheKey) { return }
    try {
        $state = Read-ToolState
        $state.branchCache[$CacheKey] = '{0}|{1}' -f $Branch, [datetime]::UtcNow.ToString('o')
        Save-ToolState -State $state
    }
    catch { Write-LogDebug "Default branch cache not saved: $($_.Exception.Message)" }
}

function Get-LegacyToken {
    param(
        [Parameter(Mandatory)]$Repository,
        [Parameter(Mandatory)][bool]$IsDryRun
    )
    $searchDirectories = @((Get-Location).ProviderPath, $Repository.Root) |
        ForEach-Object { [System.IO.Path]::GetFullPath($_) } |
        Select-Object -Unique

    foreach ($directory in $searchDirectories) {
        $envFilePath = Join-Path $directory $ENV_FILE_NAME
        if (-not (Test-Path -LiteralPath $envFilePath -PathType Leaf)) { continue }

        $tokenValue = Read-TokenFromEnvFile -EnvFilePath $envFilePath
        if (-not $tokenValue) { continue }

        Write-LogDebug "Token loaded from $envFilePath"
        Write-WarningIfEnvFileIsNotIgnored -EnvFilePath $envFilePath -Repository $Repository
        return [pscustomobject]@{ Value = $tokenValue; Source = $envFilePath }
    }

    $environmentToken = [System.Environment]::GetEnvironmentVariable($TOKEN_VARIABLE_NAME)
    if ($environmentToken) {
        return [pscustomobject]@{ Value = $environmentToken; Source = "`$env:$TOKEN_VARIABLE_NAME" }
    }
    return $null
}

function Test-AnyAccountHasToken {
    param([AllowNull()]$Config)
    if (-not $Config) { return $false }
    foreach ($entry in @($Config.Accounts)) {
        if (-not [string]::IsNullOrWhiteSpace([string]$entry.token)) { return $true }
    }
    return $false
}

function Resolve-RunAuthentication {
    param(
        [Parameter(Mandatory)]$Repository,
        [string]$RequestedAccount,
        [Parameter(Mandatory)][bool]$IsDryRun,
        [bool]$TokenRequired = $true
    )

    $config = Get-AccountsConfig
    $account = $null

    if ($RequestedAccount) {
        if ($null -eq $config) {
            throw (New-ToolException -Message "Account '$RequestedAccount' cannot be used: there is no $ACCOUNTS_FILE_NAME." -Hint 'Run -Accounts to create it, then -Accounts -TokenFor <id> to store that account PAT.')
        }
        $account = Get-AccountEntry -Config $config -Id $RequestedAccount
    }
    elseif ($config -and $config.Default) {
        $defaultId = [string]$config.Default
        $account = @($config.Accounts | Where-Object { $_.id -eq $defaultId }) | Select-Object -First 1
        if (-not $account) {
            Write-LogWarning "The active account '$defaultId' is not listed in $ACCOUNTS_FILE_NAME. Falling back to the legacy token."
        }
    }

    if ($account -and -not [string]::IsNullOrWhiteSpace([string]$account.token)) {
        $accountToken = [string]$account.token
        if (-not $script:RedactSecrets.Contains($accountToken)) { $script:RedactSecrets.Add($accountToken) }
        Write-LogDebug "Using the PAT of account '$($account.id)'"
        return [pscustomobject]@{
            Value   = $accountToken
            Source  = "account '$($account.id)'"
            Kind    = 'account'
            Account = $account
        }
    }

    $legacy = Get-LegacyToken -Repository $Repository -IsDryRun $IsDryRun
    if ($account) {
        # An account was named but has no PAT yet: keep the repository working on the legacy
        # token instead of failing, and say exactly how to fix it.
        if ($legacy) {
            Write-LogWarning "Account '$($account.id)' has no PAT yet, so the run uses the legacy token from $($legacy.Source). Add one with -Accounts -TokenFor $($account.id)."
        }
        elseif ($IsDryRun -or -not $TokenRequired) {
            if ($IsDryRun -and $TokenRequired) {
                Write-LogWarning "Account '$($account.id)' has no PAT and no legacy $TOKEN_VARIABLE_NAME was found. Continuing because -DryRun sends no API requests."
            }
            return $null
        }
        else {
            throw (New-ToolException -Message "Account '$($account.id)' has no PAT stored." -Hint "Add one with -Accounts -TokenFor $($account.id), or pass -Account with an account that has a PAT." -Details @(
                    "Accounts file: $(Get-AccountsFilePath)",
                    'Classic token: repo scope. Fine-grained token: Contents, Pull requests and Issues read/write.'))
        }
    }

    if ($legacy) {
        if (Test-AnyAccountHasToken -Config $config) {
            Write-LogWarning "No account selected, so the legacy token from $($legacy.Source) is used. Pass -Account <id> for one run, or -Accounts -SetActive <id> to remember one."
        }
        return [pscustomobject]@{
            Value   = $legacy.Value
            Source  = $legacy.Source
            Kind    = 'legacy'
            Account = $null
        }
    }

    if (-not $TokenRequired) { return $null }
    if ($IsDryRun) {
        Write-LogWarning "$TOKEN_VARIABLE_NAME not found. Continuing because -DryRun sends no API requests."
        return $null
    }
    throw (New-ToolException -Message "$TOKEN_VARIABLE_NAME was not found in an account, a .env file, or the environment." -Hint 'Provide a token using one of the options below.' -Details @(
            'Add a PAT to an account: -Accounts -TokenFor <id> (or -Accounts to list them).',
            'Select an account for this run: -Account <id>, or make one active with -Accounts -SetActive <id>.',
            "Create a token at https://github.com/settings/tokens (classic: repo scope).",
            "Add this line to .env in the repository root: $TOKEN_VARIABLE_NAME=ghp_yourTokenHere",
            "Or set it for this session: `$env:$TOKEN_VARIABLE_NAME = 'ghp_yourTokenHere'",
            'Add .env to .gitignore so the token is never committed.'))
}

function Read-TokenFromEnvFile {
    param([Parameter(Mandatory)][string]$EnvFilePath)
    $linePattern = "^\s*(?:export\s+)?$TOKEN_VARIABLE_NAME\s*=\s*(?<value>.*?)\s*$"
    foreach ($line in Get-Content -LiteralPath $EnvFilePath) {
        $match = [regex]::Match($line, $linePattern)
        if (-not $match.Success) { continue }

        $value = $match.Groups['value'].Value
        $quoted = [regex]::Match($value, '^(?<quote>["''])(?<inner>.*)\k<quote>$')
        $value = if ($quoted.Success) { $quoted.Groups['inner'].Value } else { $value -replace '\s+#.*$', '' }
        if ($value) { return $value }
    }
    return $null
}

function Write-WarningIfEnvFileIsNotIgnored {
    param(
        [Parameter(Mandatory)][string]$EnvFilePath,
        [Parameter(Mandatory)]$Repository
    )
    $normalizedRoot = [System.IO.Path]::GetFullPath($Repository.Root)
    if (-not $EnvFilePath.StartsWith($normalizedRoot, [System.StringComparison]::OrdinalIgnoreCase)) { return }

    $result = Invoke-GitCommand -Arguments @('check-ignore', '-q', '--', $EnvFilePath) -WorkingDirectory $Repository.Root
    if ($result.ExitCode -eq 1) {
        Write-LogWarning "$ENV_FILE_NAME is not git-ignored. Add it to .gitignore so the token cannot be committed."
    }
}

function Confirm-TokenIsAccepted {
    param([Parameter(Mandatory)]$Context)
    $user = Invoke-GitHubApi -Method 'Get' -Endpoint 'user' -Token $Context.Token.Value -Operation 'Authenticating with GitHub'
    $login = [string]$user.login
    Write-LogDebug "Authenticated as @$login"

    # A PAT filed under the wrong account would push and merge as the wrong person, so say
    # it loudly instead of letting the run quietly use the other identity.
    if ($Context.Account -and $Context.Account.login -and $login -ne [string]$Context.Account.login) {
        Write-LogWarning "The PAT stored for '$($Context.Account.id)' belongs to @$login, not @$($Context.Account.login). Re-paste it with -Accounts -TokenFor $($Context.Account.id), or run -Accounts -Verify."
    }
}

function Confirm-WorkflowPreconditions {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $repository = $Context.Repository
    $targetBranch = $Context.TargetBranch

    if ($options.Branch) { Confirm-RefNameIsValid -Arguments @('check-ref-format', '--branch', $options.Branch) -Description "branch name '$($options.Branch)'" -Context $Context }
    if ($options.Tag) { Confirm-RefNameIsValid -Arguments @('check-ref-format', "refs/tags/$($options.Tag)") -Description "tag name '$($options.Tag)'" -Context $Context }

    if ((Test-ShouldPushBranch -Options $options) -and -not $targetBranch) {
        throw (New-ToolException -Message 'HEAD is detached, so there is no branch to push.' -Hint 'Create one with -Branch <name>.')
    }
    if ($options.Force -and $targetBranch -and $targetBranch -in (Get-ProtectedBranchNames -Repository $repository)) {
        Confirm-DestructiveAction -Options $options -Description "Force-pushing '$targetBranch' rewrites shared history."
    }
    if ($options.Pr -and $targetBranch -eq $repository.DefaultBranch) {
        throw (New-ToolException -Message "Cannot open a pull request from the default branch '$targetBranch'." -Hint 'Use -Branch <name> to work on a separate branch.')
    }
    $tagExists = $options.Tag -and (Test-GitRefExists -Ref "refs/tags/$($options.Tag)" -Root $repository.Root)
    if ($tagExists -and -not $options.Release) {
        throw (New-ToolException -Message "Tag '$($options.Tag)' already exists." -Hint "Choose a new tag name, or delete the old one with: git tag -d $($options.Tag)")
    }
}

function Confirm-RefNameIsValid {
    param(
        [Parameter(Mandatory)][string[]]$Arguments,
        [Parameter(Mandatory)][string]$Description,
        [Parameter(Mandatory)]$Context
    )
    $result = Invoke-GitCommand -Arguments $Arguments -WorkingDirectory $Context.Repository.Root
    if ($result.ExitCode -eq 0) { return }
    throw (New-ToolException -Message "Invalid $Description." -Hint 'Names cannot contain spaces, "~", "^", ":", "?", "*", "[", "\", "..", or end with ".lock" or "/".')
}
