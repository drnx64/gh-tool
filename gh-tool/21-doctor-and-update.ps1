# ----------------------------------------------------------------------------
# dr: health check of the tool and the current repository, up: look for a newer version
# ----------------------------------------------------------------------------
$MINIMUM_GIT_VERSION = [version]'2.25.0'
$UPDATE_VERSION_PATTERN = '\$TOOL_VERSION\s*=\s*''(?<version>\d+\.\d+\.\d+)'''

function New-DoctorResult {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][ValidateSet('ok', 'warn', 'fail')][string]$Status,
        [string]$Detail = ''
    )
    return [pscustomobject]@{ Name = $Name; Status = $Status; Detail = $Detail }
}

function Write-DoctorResult {
    param([Parameter(Mandatory)]$Result)
    $glyph = switch ($Result.Status) { 'ok' { $GLYPH_SUCCESS } 'warn' { $GLYPH_WARNING } default { $GLYPH_FAILURE } }
    $color = switch ($Result.Status) { 'ok' { 'Green' } 'warn' { 'Yellow' } default { 'Red' } }
    Write-Host ('  {0} {1,-20}' -f $glyph, $Result.Name) -ForegroundColor $color -NoNewline
    Write-Host $Result.Detail
}

function Test-DoctorPowerShell {
    $version = $PSVersionTable.PSVersion
    if ($version -lt [version]'5.1') { return (New-DoctorResult 'PowerShell' 'fail' "$version, needs 5.1 or newer") }
    return (New-DoctorResult 'PowerShell' 'ok' "$version")
}

function Test-DoctorGit {
    $output = Get-GitOutputOrNull -Arguments @('--version')
    if (-not $output) { return (New-DoctorResult 'Git' 'fail' 'git was not found on PATH') }
    if ($output -notmatch '(\d+\.\d+\.\d+)') { return (New-DoctorResult 'Git' 'warn' $output) }
    if ([version]$Matches[1] -lt $MINIMUM_GIT_VERSION) { return (New-DoctorResult 'Git' 'warn' "$($Matches[1]), $MINIMUM_GIT_VERSION or newer is recommended") }
    return (New-DoctorResult 'Git' 'ok' $Matches[1])
}

function Test-DoctorModules {
    $listed = Get-Variable -Name 'TOOL_MODULE_FILES' -Scope Script -ValueOnly -ErrorAction SilentlyContinue
    if ($listed) { return (New-DoctorResult 'Modules' 'ok' "$(@($listed).Count) loaded from the gh-tool folder") }
    return (New-DoctorResult 'Modules' 'ok' 'single-file bundle')
}

function Test-DoctorToolFolder {
    $directory = Get-ToolDirectory
    $probe = Join-Path $directory ".gh-tool-write-test-$PID"
    try {
        [System.IO.File]::WriteAllText($probe, 'ok')
        Remove-Item -LiteralPath $probe -Force
        return (New-DoctorResult 'Tool folder' 'ok' "writable ($directory)")
    }
    catch { return (New-DoctorResult 'Tool folder' 'warn' "not writable, settings and undo history cannot be saved ($directory)") }
}

function Test-DoctorAccounts {
    $config = Get-AccountsConfig
    if (-not $config -or $config.Accounts.Count -eq 0) {
        $legacy = [bool]($env:GITHUB_TOKEN -or $env:GH_TOKEN)
        if ($legacy) { return (New-DoctorResult 'Accounts' 'ok' 'no accounts file, using a token from the environment') }
        return (New-DoctorResult 'Accounts' 'warn' 'no account or token yet, local verbs still work (aa <id>, then at <id>)')
    }
    $withToken = @($config.Accounts | Where-Object { $_.token }).Count
    $default = if ($config.Default) { $config.Default } else { 'none' }
    $status = if ($withToken -eq 0) { 'warn' } else { 'ok' }
    return (New-DoctorResult 'Accounts' $status "$($config.Accounts.Count) account(s), $withToken with a PAT, active: $default")
}

function Test-DoctorTokenStorage {
    if (-not (Test-IsWindowsPlatform)) { return (New-DoctorResult 'Token storage' 'ok' 'encryption is Windows-only, skipped') }
    $path = Get-AccountsFilePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return (New-DoctorResult 'Token storage' 'ok' 'nothing stored') }
    $raw = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
    $accounts = @(Get-OptionalProperty -InputObject $raw -Name 'accounts' | Where-Object { $null -ne $_ })
    $plain = @($accounts | Where-Object { $_.token -and -not ([string]$_.token).StartsWith($TOKEN_ENCRYPTED_PREFIX) }).Count
    if ($plain -gt 0) { return (New-DoctorResult 'Token storage' 'warn' "$plain PAT(s) are stored as plain text, run: ae") }
    return (New-DoctorResult 'Token storage' 'ok' 'PATs are encrypted')
}

function Test-DoctorAccountsFileSafety {
    $directory = Get-ToolDirectory
    $inside = Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree') -WorkingDirectory $directory
    if ($inside -eq 'true' -and (Test-Path -LiteralPath (Get-AccountsFilePath) -PathType Leaf)) {
        return (New-DoctorResult 'Accounts file' 'warn' 'it sits inside a git repository, so it could be committed by mistake. Move the tool out of the repo, or add gh-accounts.json to .gitignore')
    }
    return (New-DoctorResult 'Accounts file' 'ok' 'not inside a repository')
}

function Test-DoctorGitHubConnection {
    $config = Get-AccountsConfig
    $token = $null
    if ($config -and $config.Default) {
        $active = @($config.Accounts | Where-Object { $_.id -eq $config.Default } | Select-Object -First 1)
        if ($active.Count -gt 0) { $token = [string]$active[0].token }
    }
    if (-not $token) { $token = [string]$(if ($env:GITHUB_TOKEN) { $env:GITHUB_TOKEN } else { $env:GH_TOKEN }) }
    if (-not $token) { return (New-DoctorResult 'GitHub API' 'warn' 'skipped, no token available') }
    try {
        $user = Invoke-GitHubApi -Method 'Get' -Endpoint 'user' -Token $token -Operation 'Checking the token'
        return (New-DoctorResult 'GitHub API' 'ok' "reachable, authenticated as @$($user.login)")
    }
    catch { return (New-DoctorResult 'GitHub API' 'warn' "not usable: $($_.Exception.Message)") }
}

function Test-DoctorLauncher {
    if (Test-LauncherInstalled) { return (New-DoctorResult 'g launcher' 'ok' 'installed in your PowerShell profile') }
    return (New-DoctorResult 'g launcher' 'warn' 'not installed, run: ins')
}

function Test-DoctorExecutionPolicy {
    if (-not (Test-IsWindowsPlatform)) { return (New-DoctorResult 'Execution policy' 'ok' 'not applicable on this system') }
    $effective = [string](Get-ExecutionPolicy)
    if ($effective -in @('Restricted', 'AllSigned')) { return (New-DoctorResult 'Execution policy' 'warn' "$effective blocks local scripts. Run once: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned") }
    return (New-DoctorResult 'Execution policy' 'ok' $effective)
}

function Test-DoctorRepository {
    $root = Get-CurrentRepositoryRoot
    if (-not $root) { return @(New-DoctorResult 'Repository' 'ok' 'not inside a git repository, repository checks skipped') }

    $results = [System.Collections.Generic.List[object]]::new()
    $remote = Get-GitOutputOrNull -Arguments @('remote', 'get-url', $DEFAULT_REMOTE_NAME) -WorkingDirectory $root
    if (-not $remote) { $results.Add((New-DoctorResult 'Repository' 'warn' "$root has no '$DEFAULT_REMOTE_NAME' remote, GitHub verbs will not work")) }
    elseif ($remote -notmatch 'github\.com') { $results.Add((New-DoctorResult 'Repository' 'warn' "remote is not on github.com: $remote")) }
    else { $results.Add((New-DoctorResult 'Repository' 'ok' "$root")) }

    try {
        $config = Read-RepositoryConfig -Root $root
        $detail = if ($config) { "$REPOSITORY_CONFIG_FILE_NAME is valid" } else { "no $REPOSITORY_CONFIG_FILE_NAME (optional)" }
        $results.Add((New-DoctorResult 'Repo settings' 'ok' $detail))
    }
    catch { $results.Add((New-DoctorResult 'Repo settings' 'fail' $_.Exception.Message)) }

    $identity = Get-GitOutputOrNull -Arguments @('config', 'user.email') -WorkingDirectory $root
    if (-not $identity) { $results.Add((New-DoctorResult 'Git identity' 'warn' 'user.email is not set, commits will fail until you set it (git config user.email ...)')) }
    else { $results.Add((New-DoctorResult 'Git identity' 'ok' $identity)) }
    return @($results)
}

function Invoke-QuickDoctor {
    param([Parameter(Mandatory)]$Context)
    $checks = @(
        { Test-DoctorPowerShell }, { Test-DoctorGit }, { Test-DoctorModules }, { Test-DoctorToolFolder },
        { Test-DoctorExecutionPolicy }, { Test-DoctorAccounts }, { Test-DoctorTokenStorage },
        { Test-DoctorAccountsFileSafety }, { Test-DoctorGitHubConnection }, { Test-DoctorLauncher }, { Test-DoctorRepository }
    )
    Write-Host ''
    $failures = 0
    $warnings = 0
    foreach ($check in $checks) {
        foreach ($result in @(& $check)) {
            Write-DoctorResult -Result $result
            if ($result.Status -eq 'fail') { $failures++ }
            if ($result.Status -eq 'warn') { $warnings++ }
        }
    }
    Write-Host ''
    if ($failures -gt 0) {
        throw (New-ToolException -Message "$failures check(s) failed, $warnings warning(s)." -Hint 'Fix the red lines above first.')
    }
    $summary = if ($warnings -gt 0) { "No failures, $warnings warning(s)." } else { 'Everything looks good.' }
    Write-LogSuccess $summary
}

# --- update check --------------------------------------------------------------
function Test-IsAllowedUpdateUrl {
    param([Parameter(Mandatory)][string]$Url)
    return [bool]($Url -match '^https://' -or $Url -match '^http://(127\.0\.0\.1|localhost)(:\d+)?/')
}

function Invoke-QuickUpdate {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Check for updates'
    Enter-Step -Report $Context.Report -Name $stepName

    $url = [string](@($Context.Options.Values) | Select-Object -First 1)
    if (-not $url) { $url = Get-ToolSetting -Name 'updateUrl' }
    if (-not $url) {
        throw (New-ToolException -Message 'No update address is set.' -Hint 'Point it at the raw text of 01-constants.ps1 (or the bundled gh-tool.ps1): cfg updateUrl https://...')
    }
    if (-not (Test-IsAllowedUpdateUrl -Url $url)) {
        throw (New-ToolException -Message 'The update address must start with https://' -Hint 'Local test servers on 127.0.0.1 are also allowed.')
    }

    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -ErrorAction Stop -TimeoutSec $GITHUB_API_TIMEOUT_SECONDS
    }
    catch { throw (New-ToolException -Message "Could not reach $url" -Hint 'Check your connection and the address.' -Details @($_.Exception.Message)) }

    if ([string]$response.Content -notmatch $UPDATE_VERSION_PATTERN) {
        throw (New-ToolException -Message 'That address does not contain a gh-tool version.' -Hint 'It must point at a file that defines $TOOL_VERSION.')
    }
    $latest = [version]$Matches['version']
    $current = [version]$TOOL_VERSION
    if ($latest -gt $current) {
        Write-LogWarning "Version $latest is available (you have $current). Download the new files and replace the old ones."
        Complete-Step -Context $Context -Name $stepName -Detail "update available: $latest"
        return
    }
    Complete-Step -Context $Context -Name $stepName -Detail "up to date ($current)"
}
