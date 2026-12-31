# ----------------------------------------------------------------------------
# Quick actions (-Action <name> -Values ...), reached through the shortcut verbs
# ----------------------------------------------------------------------------
# Scope: none    = needs no repository and no token
#        local   = a working tree, no GitHub remote required, no token required
#        repo    = a working tree with a github.com remote
#        account = a token for the GitHub API, no working tree required
# NeedsApi: the action talks to api.github.com, so a token is mandatory (unless -DryRun).
# Quiet: print the output only, without the execution summary.
$QUICK_ACTIONS = [ordered]@{
    help       = @{ Handler = 'Invoke-QuickHelp';        Scope = 'none';    NeedsApi = $false; Quiet = $true }
    version    = @{ Handler = 'Invoke-QuickVersion';     Scope = 'none';    NeedsApi = $false; Quiet = $true }
    config     = @{ Handler = 'Invoke-QuickConfig';      Scope = 'none';    NeedsApi = $false; Quiet = $false }
    install    = @{ Handler = 'Invoke-QuickInstall';     Scope = 'none';    NeedsApi = $false; Quiet = $false }
    encrypt    = @{ Handler = 'Invoke-QuickEncrypt';     Scope = 'none';    NeedsApi = $false; Quiet = $false }
    accountbackup = @{ Handler = 'Invoke-QuickAccountBackup'; Scope = 'none'; NeedsApi = $false; Quiet = $false }
    ignore     = @{ Handler = 'Invoke-QuickIgnore';      Scope = 'none';    NeedsApi = $false; Quiet = $false }
    license    = @{ Handler = 'Invoke-QuickLicense';     Scope = 'none';    NeedsApi = $false; Quiet = $false }
    pin        = @{ Handler = 'Invoke-QuickPin';         Scope = 'local';   NeedsApi = $false; Quiet = $false }
    scan       = @{ Handler = 'Invoke-QuickScan';        Scope = 'local';   NeedsApi = $false; Quiet = $false }
    hooks      = @{ Handler = 'Invoke-QuickHooks';       Scope = 'local';   NeedsApi = $false; Quiet = $false }
    worktree   = @{ Handler = 'Invoke-QuickWorktree';    Scope = 'local';   NeedsApi = $false; Quiet = $false }
    conflicts  = @{ Handler = 'Invoke-QuickConflicts';   Scope = 'local';   NeedsApi = $false; Quiet = $false }
    branches   = @{ Handler = 'Invoke-QuickBranches';    Scope = 'local';   NeedsApi = $false; Quiet = $true }
    delbranch  = @{ Handler = 'Invoke-QuickDeleteBranch'; Scope = 'local';  NeedsApi = $false; Quiet = $false }
    cleanup    = @{ Handler = 'Invoke-QuickCleanup';     Scope = 'local';   NeedsApi = $false; Quiet = $false }
    undo       = @{ Handler = 'Invoke-QuickUndo';        Scope = 'local';   NeedsApi = $false; Quiet = $false }
    stash      = @{ Handler = 'Invoke-QuickStash';       Scope = 'local';   NeedsApi = $false; Quiet = $false }
    stashpop   = @{ Handler = 'Invoke-QuickStashPop';    Scope = 'local';   NeedsApi = $false; Quiet = $false }
    stashlist  = @{ Handler = 'Invoke-QuickStashList';   Scope = 'local';   NeedsApi = $false; Quiet = $true }
    revert     = @{ Handler = 'Invoke-QuickRevert';      Scope = 'repo';    NeedsApi = $false; Quiet = $false }
    pull       = @{ Handler = 'Invoke-QuickPull';        Scope = 'repo';    NeedsApi = $false; Quiet = $false }
    rebase     = @{ Handler = 'Invoke-QuickRebase';      Scope = 'repo';    NeedsApi = $false; Quiet = $false }
    merge      = @{ Handler = 'Invoke-QuickMerge';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    comment    = @{ Handler = 'Invoke-QuickComment';     Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    close      = @{ Handler = 'Invoke-QuickClose';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    reopen     = @{ Handler = 'Invoke-QuickReopen';      Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    label      = @{ Handler = 'Invoke-QuickLabel';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    reviewers  = @{ Handler = 'Invoke-QuickReviewers';   Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    issues     = @{ Handler = 'Invoke-QuickIssues';      Scope = 'repo';    NeedsApi = $true;  Quiet = $true }
    runs       = @{ Handler = 'Invoke-QuickRuns';        Scope = 'repo';    NeedsApi = $true;  Quiet = $true }
    rerun      = @{ Handler = 'Invoke-QuickRerun';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    pages      = @{ Handler = 'Invoke-QuickPages';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    visibility = @{ Handler = 'Invoke-QuickVisibility';  Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    init       = @{ Handler = 'Invoke-QuickInit';        Scope = 'account'; NeedsApi = $true;  Quiet = $false }
    clone      = @{ Handler = 'Invoke-QuickClone';       Scope = 'account'; NeedsApi = $false; Quiet = $false }
    fork       = @{ Handler = 'Invoke-QuickFork';        Scope = 'account'; NeedsApi = $true;  Quiet = $false }
    repos      = @{ Handler = 'Invoke-QuickRepos';       Scope = 'account'; NeedsApi = $true;  Quiet = $true }
    repodel    = @{ Handler = 'Invoke-QuickRepoDelete';  Scope = 'account'; NeedsApi = $true;  Quiet = $false }
    gist       = @{ Handler = 'Invoke-QuickGist';        Scope = 'account'; NeedsApi = $true;  Quiet = $false }
}

$GITIGNORE_TEMPLATES = [ordered]@{
    base    = @('.env', '.env.*', '!.env.example', '*.log', '.DS_Store', 'Thumbs.db')
    web     = @('node_modules/', 'dist/', 'build/', '.cache/', '*.local')
    node    = @('node_modules/', 'npm-debug.log*', 'yarn-error.log*', 'dist/', 'coverage/', '.next/', '.nuxt/', '.parcel-cache/')
    python  = @('__pycache__/', '*.py[cod]', '.venv/', 'venv/', '.pytest_cache/', '.mypy_cache/', '*.egg-info/', 'dist/', 'build/')
    dotnet  = @('bin/', 'obj/', '*.user', '.vs/', '*.suo', 'packages/')
    java    = @('*.class', 'target/', '.gradle/', 'build/', 'out/')
    windows = @('Thumbs.db', 'ehthumbs.db', 'Desktop.ini', '$RECYCLE.BIN/', '*.lnk')
    vscode  = @('.vscode/', '.idea/', '*.swp')
}

$LICENSE_TEMPLATES = @{
    mit       = @'
MIT License

Copyright (c) {year} {holder}

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
'@
    unlicense = @'
This is free and unencumbered software released into the public domain.

Anyone is free to copy, modify, publish, use, compile, sell, or
distribute this software, either in source code form or as a compiled
binary, for any purpose, commercial or non-commercial, and by any means.

In jurisdictions that recognize copyright laws, the author or authors
of this software dedicate any and all copyright interest in the
software to the public domain. We make this dedication for the benefit
of the public at large and to the detriment of our heirs and
successors. We intend this dedication to be an overt act of
relinquishment in perpetuity of all present and future rights to this
software under copyright law.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS BE LIABLE FOR ANY CLAIM, DAMAGES OR
OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE,
ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
OTHER DEALINGS IN THE SOFTWARE.

For more information, please refer to <https://unlicense.org>
'@
}

function Register-QuickAction {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Handler,
        [Parameter(Mandatory)][ValidateSet('none', 'local', 'repo', 'account')][string]$Scope,
        [bool]$NeedsApi = $false,
        [bool]$Quiet = $false
    )
    if ($QUICK_ACTIONS.Contains($Name)) { throw "gh-tool: duplicate quick action '$Name'." }
    $QUICK_ACTIONS[$Name] = @{ Handler = $Handler; Scope = $Scope; NeedsApi = $NeedsApi; Quiet = $Quiet }
}

function Test-QuickActionNeedsApi {
    param([Parameter(Mandatory)]$Options)
    if (-not $Options.Action) { return $false }
    $definition = $QUICK_ACTIONS[[string]$Options.Action]
    return [bool]($definition -and $definition.NeedsApi)
}

function Test-QuickActionIsLocal {
    param([Parameter(Mandatory)]$Options)
    if (-not $Options.Action) { return $false }
    $definition = $QUICK_ACTIONS[[string]$Options.Action]
    return [bool]($definition -and $definition.Scope -eq 'local')
}

function Get-QuickViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()
    if (-not $QUICK_ACTIONS.Contains([string]$Options.Action)) {
        $violations.Add("Unknown action '$($Options.Action)'. Known: $(@($QUICK_ACTIONS.Keys) -join ', ').")
    }
    if ($Options.Action -eq 'push' -and $Options.NoPush) {
        $violations.Add('push cannot be combined with --no-push.')
    }
    return $violations
}

function Get-WorkingRoot {
    $root = Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel')
    if ($root) { return $root }
    return (Get-Location).ProviderPath
}

function ConvertFrom-RepositoryReference {
    param(
        [Parameter(Mandatory)][string]$Text,
        [string]$DefaultOwner = ''
    )
    $clean = $Text.Trim()
    if ($clean -match '^(?:https?://github\.com/|git@github\.com:)(?<owner>[^/]+)/(?<name>[^/]+?)(?:\.git)?/?$') {
        return @{ Owner = $Matches['owner']; Name = $Matches['name'] }
    }
    if ($clean -match '^(?<owner>[A-Za-z0-9-]+)/(?<name>[A-Za-z0-9._-]+)$') {
        return @{ Owner = $Matches['owner']; Name = $Matches['name'] }
    }
    if ($DefaultOwner -and $clean -match '^[A-Za-z0-9._-]+$') {
        return @{ Owner = $DefaultOwner; Name = $clean }
    }
    throw (New-ToolException -Message "'$Text' is not a repository reference." -Hint 'Use owner/name, a github.com URL, or just a name for one of your own repositories.')
}

function Get-AuthenticatedLogin {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Account -and $Context.Token -and $Context.Token.Kind -eq 'account') {
        $storedLogin = [string](Get-OptionalProperty -InputObject $Context.Account -Name 'login')
        if ($storedLogin) { return $storedLogin }
    }
    if ($Context.Token -and -not $Context.Options.DryRun) {
        $user = Invoke-GitHubApi -Method 'Get' -Endpoint 'user' -Token $Context.Token.Value -Operation 'Reading the authenticated user'
        return [string]$user.login
    }
    return $null
}

function Resolve-QuickTargetNumber {
    param(
        [Parameter(Mandatory)]$Context,
        [int]$Number = 0
    )
    if ($Number -gt 0) { return $Number }
    if ($Context.Options.DryRun) { return 0 }
    $Context.Options.PrNumber = 0
    return (Resolve-PullRequestNumber -Context $Context)
}

function Format-TargetNumber {
    param([int]$Number)
    if ($Number -gt 0) { return "$Number" }
    return '<number>'
}

function New-QuickMinimalContext {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    return [pscustomobject]@{ Options = $Options; Report = $Report; Repository = $null; Token = $null; Account = $null; TargetBranch = $null }
}

# A token-and-git context for actions that talk to GitHub but need no repository (init, clone, gist, ...).
function New-AccountContext {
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

    $needsApi = Test-QuickActionNeedsApi -Options $Options
    $auth = Resolve-RunAuthentication -Repository ([pscustomobject]@{ Root = $searchRoot }) -RequestedAccount $Options.Account -IsDryRun ([bool]$Options.DryRun) -TokenRequired $needsApi
    $token = if ($auth) { [pscustomobject]@{ Value = $auth.Value; Source = $auth.Source; Kind = $auth.Kind } } else { $null }

    if ($token -and $token.Kind -eq 'account') {
        $script:PreviousGhToken = $env:GH_TOKEN
        $script:GhTokenTouched = $true
        $env:GH_TOKEN = $token.Value
    }

    $context = [pscustomobject]@{
        Options      = $Options
        Repository   = [pscustomobject]@{ Root = $root; RemoteName = $DEFAULT_REMOTE_NAME; DefaultBranch = $FALLBACK_DEFAULT_BRANCH; Owner = $null; Name = $null }
        Token        = $token
        Account      = if ($auth) { $auth.Account } else { $null }
        Report       = $Report
        TargetBranch = $null
    }
    if ($needsApi -and $token -and -not $Options.DryRun) { Confirm-TokenIsAccepted -Context $context }

    $tokenSource = if ($token) { $token.Source } else { 'no token' }
    Write-StepResult -Report $Report -Name 'Validate environment' -Outcome 'Success' -Detail "as $tokenSource"
    return $context
}

function Invoke-QuickWorkflow {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    $action = [string]$Options.Action
    $definition = $QUICK_ACTIONS[$action]
    if (-not $definition) {
        throw (New-ToolException -Message "Unknown action '$action'." -Hint "Known: $(@($QUICK_ACTIONS.Keys) -join ', ')")
    }

    $context = switch ($definition.Scope) {
        'none' { New-QuickMinimalContext -Options $Options -Report $Report }
        'account' { New-AccountContext -Options $Options -Report $Report }
        default { New-ToolContext -Options $Options -Report $Report }
    }
    if ($definition.Quiet) { $Report.Quiet = $true }
    if ($action -in $JOURNALED_ACTIONS -and (Get-OptionalProperty -InputObject $context -Name 'Repository')) { Save-ActionSnapshot -Context $context -Action $action }
    & $definition.Handler -Context $context
}

# --- tool actions ------------------------------------------------------------
function Invoke-QuickHelp {
    param([Parameter(Mandatory)]$Context)
    $topic = @($Context.Options.Values) | Select-Object -First 1
    Show-QuickHelp -Verb ([string]$topic)
}

function Invoke-QuickVersion {
    param([Parameter(Mandatory)]$Context)
    Write-Host ''
    Write-TreeLine -Text "Version      $TOOL_VERSION" -IsLast $false
    Write-TreeLine -Text "Script       $script:ToolEntryPath" -IsLast $false
    Write-TreeLine -Text "Accounts     $(Get-AccountsFilePath)" -IsLast $false
    Write-TreeLine -Text "Settings     $(Get-ToolStatePath)" -IsLast $false
    Write-TreeLine -Text "PowerShell   $($PSVersionTable.PSVersion)" -IsLast $false
    Write-TreeLine -Text ('Git          ' + [string](Get-GitOutputOrNull -Arguments @('--version'))) -IsLast $true
}

function Invoke-QuickConfig {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Settings'
    $options = $Context.Options
    $values = @($options.Values)
    $state = Read-ToolState

    if ($values.Count -eq 0) {
        Write-Host ''
        foreach ($key in $TOOL_SETTING_DEFAULTS.Keys) {
            $isCustom = $state.settings.ContainsKey($key)
            $current = if ($isCustom) { [string]$state.settings[$key] } else { [string]$TOOL_SETTING_DEFAULTS[$key] }
            $note = if ($isCustom) { '' } else { '  (default)' }
            Write-Host ('  {0,-20}{1}{2}' -f $key, $current, $note)
        }
        Write-Host ''
        Write-Host '  Change one with: cfg <key> <value>     Reset with: cfg <key> default' -ForegroundColor DarkGray
        $Context.Report.Quiet = $true
        return
    }

    Enter-Step -Report $Context.Report -Name $stepName
    $key = [string]$values[0]
    $matchedKey = @($TOOL_SETTING_DEFAULTS.Keys | Where-Object { $_ -eq $key }) | Select-Object -First 1
    if (-not $matchedKey) {
        throw (New-ToolException -Message "Unknown setting '$key'." -Hint "Known settings: $(@($TOOL_SETTING_DEFAULTS.Keys) -join ', ')")
    }
    if ($values.Count -eq 1) {
        $current = if ($state.settings.ContainsKey($matchedKey)) { $state.settings[$matchedKey] } else { $TOOL_SETTING_DEFAULTS[$matchedKey] }
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "$matchedKey = $current"
        return
    }

    $newValue = (@($values | Select-Object -Skip 1) -join ',').Trim()
    if ($newValue -eq 'default') {
        $null = $state.settings.Remove($matchedKey)
        $newValue = [string]$TOOL_SETTING_DEFAULTS[$matchedKey]
    }
    else {
        if ($matchedKey -eq 'mergeMethod' -and $newValue -notin @('merge', 'squash', 'rebase')) {
            throw (New-ToolException -Message "'$newValue' is not a merge method." -Hint 'Use merge, squash, or rebase.')
        }
        $state.settings[$matchedKey] = $newValue
    }
    if (-not $options.DryRun) { Save-ToolState -State $state }
    Complete-Step -Context $Context -Name $stepName -Detail "$matchedKey = $newValue"
}

function Get-LauncherCompleterScript {
    param([Parameter(Mandatory)][string]$AccountsFilePath)
    $verbList = (($SHORTCUTS | ForEach-Object { "'$($_.Verb)'" }) -join ', ')
    $flagList = ((($GNU_OPTION_TABLE.Keys | Sort-Object) | ForEach-Object { "'$_'" }) -join ', ')
    $accountsLiteral = ConvertTo-SingleQuotedLiteral -Text $AccountsFilePath
    return @"
Register-ArgumentCompleter -CommandName g -ScriptBlock {
    param(`$wordToComplete, `$commandAst, `$cursorPosition)
    `$verbs = @($verbList)
    `$flags = @($flagList)
    `$subcommands = @{
        'run' = @('list', 'view', 'logs', 'watch', 'dispatch', 'cancel', 'rerun')
        'checks' = @('pr', 'commit')
        'release' = @('list', 'view', 'create', 'delete')
        'labels' = @('list', 'create', 'edit', 'delete')
        'milestones' = @('list', 'view', 'create', 'edit', 'delete')
        'projects' = @('list', 'view', 'add', 'remove')
        'secrets' = @('list', 'set', 'delete')
        'vars' = @('list', 'view', 'set', 'delete')
        'search' = @('repos', 'code', 'issues', 'prs')
        'oops' = @('list')
        'bump' = @('major', 'minor', 'patch')
        'pick' = @('branches', 'stashes')
        'worktree' = @('add', 'remove', 'prune', 'list')
        'ins' = @('remove', 'show')
    }
    `$branchVerbs = @('br', 'ck', 'bd', 'rb', 'run', 'checks')
    `$prVerbs = @('pv', 'wt', 'ub', 'bs', 'mg', 'co', 'cx', 'ro', 'lb', 'rr', 'checks')
    `$repoVerbs = @('cn', 'fk', 'rd', 'vs')
    `$elements = @(`$commandAst.CommandElements | ForEach-Object { `$_.ToString() })
    `$completeVerb = (`$elements.Count -le 1) -or (`$elements.Count -eq 2 -and `$wordToComplete)
    `$candidates = @()
    if (`$completeVerb) { `$candidates = `$verbs }
    elseif (`$wordToComplete -like '--*') { `$candidates = `$flags }
    elseif (`$subcommands.ContainsKey(`$elements[1]) -and `$elements.Count -le 3) { `$candidates = @(`$subcommands[`$elements[1]]) }
    elseif (`$branchVerbs -contains `$elements[1]) {
        `$candidates = @(& git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>`$null) + @(& git tag --list 2>`$null)
    }
    elseif (`$prVerbs -contains `$elements[1] -and (Get-Command gh -ErrorAction SilentlyContinue)) {
        `$candidates = @(& gh pr list --state all --limit 30 --json number --jq '.[].number' 2>`$null)
    }
    elseif (`$repoVerbs -contains `$elements[1] -and (Get-Command gh -ErrorAction SilentlyContinue)) {
        `$candidates = @(& gh repo list --limit 50 --json nameWithOwner --jq '.[].nameWithOwner' 2>`$null)
    }
    elseif (@('au', 'at', 'ar', 'an') -contains `$elements[1] -and (Test-Path -LiteralPath $accountsLiteral)) {
        `$candidates = @((Get-Content -LiteralPath $accountsLiteral -Raw | ConvertFrom-Json).accounts | ForEach-Object { `$_.id })
    }
    `$candidates | Where-Object { `$_ -like "`$wordToComplete*" } | ForEach-Object {
        [System.Management.Automation.CompletionResult]::new(`$_, `$_, 'ParameterValue', `$_)
    }
}
"@
}

function Get-LauncherBlock {
    $scriptLiteral = ConvertTo-SingleQuotedLiteral -Text $script:ToolEntryPath
    $completer = Get-LauncherCompleterScript -AccountsFilePath (Get-AccountsFilePath)
    return (@(
            $PROFILE_BLOCK_START
            "function g { & $scriptLiteral @args }"
            $completer.TrimEnd()
            $PROFILE_BLOCK_END
        ) -join "`n")
}

function Remove-LauncherBlock {
    param([AllowEmptyString()][string]$ProfileText = '')
    $pattern = '(?s)\r?\n?' + [regex]::Escape($PROFILE_BLOCK_START) + '.*?' + [regex]::Escape($PROFILE_BLOCK_END) + '\r?\n?'
    return ([regex]::Replace($ProfileText, $pattern, "`n")).TrimEnd()
}

function Invoke-QuickInstall {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Launcher'
    $options = $Context.Options
    $mode = [string](@($options.Values) | Select-Object -First 1)
    $block = Get-LauncherBlock

    if ($mode -eq 'show') {
        Write-Host ''
        Write-Host $block
        $Context.Report.Quiet = $true
        return
    }

    $profilePath = if ($PROFILE) { [string]$PROFILE.CurrentUserAllHosts } else { '' }
    if (-not $profilePath) {
        throw (New-ToolException -Message 'This PowerShell host has no profile path.' -Hint 'Run ins show and paste the block into your profile by hand.')
    }

    Enter-Step -Report $Context.Report -Name $stepName
    $existing = if (Test-Path -LiteralPath $profilePath -PathType Leaf) { [System.IO.File]::ReadAllText($profilePath) } else { '' }
    $cleaned = Remove-LauncherBlock -ProfileText $existing

    if ($mode -eq 'remove') {
        if ($options.DryRun) { Write-LogDryRun "remove the launcher block from $profilePath"; Complete-Step -Context $Context -Name $stepName -Detail 'would remove g'; return }
        if ($cleaned -eq $existing.TrimEnd()) {
            Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'no launcher block found'
            return
        }
        [System.IO.File]::WriteAllText($profilePath, $cleaned + "`n", [System.Text.UTF8Encoding]::new($true))
        Complete-Step -Context $Context -Name $stepName -Detail "removed g from $profilePath"
        return
    }

    $newText = if ($cleaned) { $cleaned + "`n`n" + $block + "`n" } else { $block + "`n" }
    if ($options.DryRun) {
        Write-LogDryRun "write the launcher block to $profilePath"
        Complete-Step -Context $Context -Name $stepName -Detail 'would install g'
        return
    }
    $profileDirectory = Split-Path -Parent $profilePath
    if ($profileDirectory -and -not (Test-Path -LiteralPath $profileDirectory)) { $null = New-Item -ItemType Directory -Path $profileDirectory -Force }
    [System.IO.File]::WriteAllText($profilePath, $newText, [System.Text.UTF8Encoding]::new($true))
    Complete-Step -Context $Context -Name $stepName -Detail "g installed in $profilePath"
    Write-LogInfo 'Open a new PowerShell window (or run: . $PROFILE.CurrentUserAllHosts) and type: g h'
    if ($PSVersionTable.PSVersion.Major -ge 6 -and (Test-IsWindowsPlatform)) {
        Write-LogInfo 'Windows PowerShell 5.1 has its own profile: run this once there too if you use both.'
    }
}

function Invoke-QuickEncrypt {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Encrypt tokens'
    Enter-Step -Report $Context.Report -Name $stepName
    if (-not (Test-IsWindowsPlatform)) {
        throw (New-ToolException -Message 'Token encryption uses Windows DPAPI and is only available on Windows.' -Hint 'On this platform keep gh-accounts.json private (chmod 600).')
    }
    $config = Get-AccountsConfig
    if (-not $config) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "no $ACCOUNTS_FILE_NAME yet"
        return
    }
    $plain = @($config.Accounts | Where-Object { $_.token }).Count
    if ($Context.Options.DryRun) {
        Write-LogDryRun "encrypt $plain stored PAT(s) in $($config.Path)"
        Complete-Step -Context $Context -Name $stepName -Detail "$plain PAT(s) would be encrypted"
        return
    }
    $null = Save-AccountsConfig -Config $config
    Complete-Step -Context $Context -Name $stepName -Detail "$plain PAT(s) now encrypted for this Windows user"
}

function Get-IgnoreRulesForTemplates {
    param([Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Names)
    $selected = [System.Collections.Generic.List[string]]::new()
    foreach ($name in $Names) {
        $key = $name.ToLowerInvariant()
        if (-not $GITIGNORE_TEMPLATES.Contains($key)) {
            throw (New-ToolException -Message "No .gitignore template named '$name'." -Hint "Templates: $(@($GITIGNORE_TEMPLATES.Keys) -join ', ')")
        }
        if (-not $selected.Contains($key)) { $selected.Add($key) }
    }
    return @($selected)
}

function Add-GitIgnoreRules {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string[]]$TemplateNames
    )
    $path = Join-Path $Root '.gitignore'
    $existingText = if (Test-Path -LiteralPath $path -PathType Leaf) { [System.IO.File]::ReadAllText($path) } else { '' }
    $present = [System.Collections.Generic.HashSet[string]]::new([string[]]@($existingText -split "`r?`n" | ForEach-Object { $_.Trim() }))

    $additions = [System.Collections.Generic.List[string]]::new()
    $addedCount = 0
    foreach ($name in $TemplateNames) {
        $missing = @($GITIGNORE_TEMPLATES[$name] | Where-Object { -not $present.Contains($_) })
        if ($missing.Count -eq 0) { continue }
        if ($additions.Count -gt 0 -or $existingText.TrimEnd()) { $additions.Add('') }
        $additions.Add("# $name")
        foreach ($rule in $missing) { $additions.Add($rule); [void]$present.Add($rule); $addedCount++ }
    }
    if ($addedCount -eq 0) { return 0 }

    $prefix = if ($existingText -and -not $existingText.EndsWith("`n")) { "`n" } else { '' }
    [System.IO.File]::WriteAllText($path, $existingText + $prefix + ($additions -join "`n") + "`n", [System.Text.UTF8Encoding]::new($false))
    return $addedCount
}

function Invoke-QuickIgnore {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Update .gitignore'
    Enter-Step -Report $Context.Report -Name $stepName

    $requested = @($Context.Options.Values)
    if ($requested.Count -eq 0) {
        throw (New-ToolException -Message 'ig needs at least one template.' -Hint "Templates: $(@($GITIGNORE_TEMPLATES.Keys) -join ', ')")
    }
    $names = Get-IgnoreRulesForTemplates -Names $requested
    $root = Get-WorkingRoot
    if ($Context.Options.DryRun) {
        Write-LogDryRun "add the $($names -join ', ') rules to $(Join-Path $root '.gitignore')"
        Complete-Step -Context $Context -Name $stepName -Detail "templates: $($names -join ', ')"
        return
    }
    $added = Add-GitIgnoreRules -Root $root -TemplateNames $names
    $detail = if ($added -gt 0) { "$added rule(s) added for $($names -join ', ')" } else { 'already up to date' }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
    if ($added -gt 0) { Write-LogInfo 'Files that are already tracked stay tracked; untrack one with: git rm --cached <file>' }
}

function Invoke-QuickLicense {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Write LICENSE'
    Enter-Step -Report $Context.Report -Name $stepName

    $kind = (Get-FirstValueLowercase -Values $Context.Options.Values)
    if (-not $kind) { $kind = 'mit' }
    if (-not $LICENSE_TEMPLATES.ContainsKey($kind)) {
        throw (New-ToolException -Message "No license template named '$kind'." -Hint "Available: $(@($LICENSE_TEMPLATES.Keys | Sort-Object) -join ', ')")
    }
    $root = Get-WorkingRoot
    $path = Join-Path $root 'LICENSE'
    if ((Test-Path -LiteralPath $path) -and -not $Context.Options.Yes) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'LICENSE already exists (use --yes to replace it)'
        return
    }
    $holder = Get-GitOutputOrNull -Arguments @('config', '--get', 'user.name')
    if (-not $holder) { $holder = [Environment]::UserName }
    $text = $LICENSE_TEMPLATES[$kind].Replace('{year}', [string](Get-Date).Year).Replace('{holder}', $holder)

    if ($Context.Options.DryRun) {
        Write-LogDryRun "write the $kind license for $holder to $path"
        Complete-Step -Context $Context -Name $stepName -Detail $kind
        return
    }
    [System.IO.File]::WriteAllText($path, $text.TrimEnd() + "`n", [System.Text.UTF8Encoding]::new($false))
    Complete-Step -Context $Context -Name $stepName -Detail "$kind license for $holder"
}

function Invoke-QuickPin {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pin account'
    $options = $Context.Options
    $key = Get-RepositoryKey -Repository $Context.Repository
    if (-not $key) { throw (New-ToolException -Message 'This repository cannot be identified.' -Hint 'Run it inside a Git working tree.') }

    $state = Read-ToolState
    $requested = [string](@($options.Values) | Select-Object -First 1)
    if (-not $requested) {
        $current = if ($state.pins.ContainsKey($key)) { [string]$state.pins[$key] } else { 'none' }
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "$key is pinned to: $current"
        return
    }

    Enter-Step -Report $Context.Report -Name $stepName
    if (Test-IsClearAccountValue -Value $requested) {
        $null = $state.pins.Remove($key)
        if (-not $options.DryRun) { Save-ToolState -State $state }
        Complete-Step -Context $Context -Name $stepName -Detail "$key is no longer pinned"
        return
    }

    $config = Get-AccountsConfig
    if (-not $config) { throw (New-ToolException -Message "There is no $ACCOUNTS_FILE_NAME yet." -Hint 'Run ac to create it.') }
    $entry = Get-AccountEntry -Config $config -Id $requested
    $state.pins[$key] = $entry.id
    if (-not $options.DryRun) { Save-ToolState -State $state }
    Complete-Step -Context $Context -Name $stepName -Detail "$key now uses account '$($entry.id)'"
}
