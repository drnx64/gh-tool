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

function Get-UpdateVersionContent {
    param([AllowEmptyString()][string]$Url = '')
    $override = [string]$env:GH_TOOL_UPDATE_FILE
    if ($override) {
        if (-not (Test-Path -LiteralPath $override -PathType Leaf)) {
            throw (New-ToolException -Message "GH_TOOL_UPDATE_FILE points at a missing file: $override" -Hint 'This environment variable is a testing seam; unset it for normal update checks.')
        }
        return [System.IO.File]::ReadAllText($override)
    }
    try {
        $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -ErrorAction Stop -TimeoutSec $GITHUB_API_TIMEOUT_SECONDS
    }
    catch { throw (New-ToolException -Message "Could not reach $Url" -Hint 'Check your connection and the address.' -Details @($_.Exception.Message)) }
    return [string]$response.Content
}

function Get-ToolUpdateArchiveSource {
    $override = [string]$env:GH_TOOL_UPDATE_ZIP_URL
    if ($override) {
        if ($override -match '^https://' -or $override -match '^http://(127\.0\.0\.1|localhost)(:\d+)?/' -or (Test-Path -LiteralPath $override -PathType Leaf)) {
            return $override
        }
        throw (New-ToolException -Message 'GH_TOOL_UPDATE_ZIP_URL must be https://, localhost http://, or an existing file.' -Hint 'This environment variable is a testing seam; unset it for normal updates.')
    }
    return $TOOL_REPO_ZIP_URL
}

function Expand-ToolUpdateArchive {
    param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Destination)
    $archivePath = Join-Path $Destination 'gh-tool-update.zip'
    if (Test-Path -LiteralPath $Source -PathType Leaf) {
        Copy-Item -LiteralPath $Source -Destination $archivePath -Force
    }
    else {
        try {
            Invoke-WebRequest -Uri $Source -OutFile $archivePath -UseBasicParsing -ErrorAction Stop -TimeoutSec $GITHUB_API_TIMEOUT_SECONDS
        }
        catch {
            throw (New-ToolException -Message "Could not download the update from $Source" -Hint 'Check the network connection and try again.' -Details @($_.Exception.Message))
        }
    }

    $extractRoot = Join-Path $Destination 'extracted'
    Expand-Archive -LiteralPath $archivePath -DestinationPath $extractRoot -Force
    $candidates = @((Get-Item -LiteralPath $extractRoot)) + @(Get-ChildItem -LiteralPath $extractRoot -Directory)
    foreach ($candidate in $candidates) {
        $entryPath = Join-Path $candidate.FullName 'gh-tool.ps1'
        $moduleDirectory = Join-Path $candidate.FullName 'gh-tool'
        if ((Test-Path -LiteralPath $entryPath -PathType Leaf) -and (Test-Path -LiteralPath $moduleDirectory -PathType Container)) {
            return $candidate.FullName
        }
    }
    throw (New-ToolException -Message 'The downloaded archive does not look like a gh-tool release.' -Hint 'It must contain gh-tool.ps1 and the gh-tool folder.')
}

function Get-ToolVersionFromFolder {
    param([Parameter(Mandatory)][string]$Folder)
    $candidates = @(
        (Join-Path (Join-Path $Folder 'gh-tool') '01-constants.ps1'),
        (Join-Path $Folder 'gh-tool.ps1')
    )
    foreach ($path in $candidates) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        $text = [System.IO.File]::ReadAllText($path)
        if ($text -match $UPDATE_VERSION_PATTERN) { return [version]$Matches['version'] }
    }
    return $null
}

function Copy-ToolUpdateDirectory {
    param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Destination)
    if (-not (Test-Path -LiteralPath $Destination -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $Destination -Force
    }
    foreach ($item in @(Get-ChildItem -LiteralPath $Source -Force)) {
        if ($item.Name -eq '.git') { continue }
        $target = Join-Path $Destination $item.Name
        if ($item.PSIsContainer) {
            Copy-ToolUpdateDirectory -Source $item.FullName -Destination $target
        }
        else {
            if ($TOOL_DATA_FILE_NAMES -contains $item.Name) { continue }
            Copy-Item -LiteralPath $item.FullName -Destination $target -Force
        }
    }
}

function Copy-ToolUpdateFiles {
    param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Destination)
    foreach ($item in @(Get-ChildItem -LiteralPath $Source -Force)) {
        if ($item.Name -eq '.git') { continue }
        $target = Join-Path $Destination $item.Name
        if ($item.PSIsContainer) {
            Copy-ToolUpdateDirectory -Source $item.FullName -Destination $target
        }
        else {
            if ($TOOL_DATA_FILE_NAMES -contains $item.Name) { continue }
            Copy-Item -LiteralPath $item.FullName -Destination $target -Force
        }
    }
}

function Update-ToolFiles {
    param([Parameter(Mandatory)][version]$LatestVersion)
    $toolDirectory = Get-ToolDirectory
    $source = Get-ToolUpdateArchiveSource
    $dataFiles = @($TOOL_DATA_FILE_NAMES | Where-Object { Test-Path -LiteralPath (Join-Path $toolDirectory $_) -PathType Leaf })

    $tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('gh-tool-update-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    $null = New-Item -ItemType Directory -Path $tempRoot -Force
    try {
        $extractedRoot = Expand-ToolUpdateArchive -Source $source -Destination $tempRoot
        $downloadedVersion = Get-ToolVersionFromFolder -Folder $extractedRoot
        if ($null -eq $downloadedVersion) {
            throw (New-ToolException -Message 'The downloaded archive does not declare a gh-tool version.' -Hint 'It must contain gh-tool\01-constants.ps1 or gh-tool.ps1 with $TOOL_VERSION.')
        }
        if ($downloadedVersion -lt $LatestVersion) {
            throw (New-ToolException -Message "The downloaded archive is version $downloadedVersion, older than $LatestVersion." -Hint 'Try again later, or download the release manually.')
        }

        Copy-ToolUpdateFiles -Source $extractedRoot -Destination $toolDirectory

        $skillPath = Join-Path $toolDirectory $SKILL_FILE_NAME
        $skillNote = 'no SKILL.md'
        if (Test-Path -LiteralPath $skillPath -PathType Leaf) {
            $original = [System.IO.File]::ReadAllText($skillPath)
            $patched = Update-SkillContentPaths -Content $original -ScriptPath ([string]$script:ToolEntryPath) -RootPath $toolDirectory
            if ($patched -ne $original) { Write-SkillFile -Path $skillPath -Content $patched }
            if (-not $patched.Contains([string]$script:ToolEntryPath)) {
                Write-LogWarning "$SKILL_FILE_NAME does not mention $($script:ToolEntryPath); check its path references."
            }
            $refreshed = @(Update-InstalledSkillCopies -SkillPath $skillPath)
            $skillNote = if ($refreshed.Count -gt 0) { "SKILL.md updated, $($refreshed.Count) agent copy(ies) refreshed" } else { 'SKILL.md updated' }
        }

        $kept = if ($dataFiles.Count -gt 0) { "kept $($dataFiles -join ', ')" } else { 'no data files present' }
        return "updated $TOOL_VERSION -> $downloadedVersion; $kept; $skillNote"
    }
    finally {
        if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

function Invoke-ToolSelfUpdate {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][version]$LatestVersion,
        [Parameter(Mandatory)][string]$StepName
    )
    $toolDirectory = Get-ToolDirectory
    $source = Get-ToolUpdateArchiveSource
    $dataFiles = @($TOOL_DATA_FILE_NAMES | Where-Object { Test-Path -LiteralPath (Join-Path $toolDirectory $_) -PathType Leaf })

    if ($Context.Options.DryRun) {
        Write-LogDryRun "download $source and replace the tool files in $toolDirectory"
        $keepNote = if ($dataFiles.Count -gt 0) { $dataFiles -join ', ' } else { 'no data files present' }
        Write-LogDryRun "keep data files: $keepNote"
        Complete-Step -Context $Context -Name $StepName -Detail "would update $TOOL_VERSION -> $LatestVersion"
        return
    }

    $detail = Update-ToolFiles -LatestVersion $LatestVersion
    Complete-Step -Context $Context -Name $StepName -Detail $detail
    Write-LogInfo 'The new version takes effect on the next run.'
}

function Invoke-QuickUpdate {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Check for updates'
    Enter-Step -Report $Context.Report -Name $stepName

    $url = [string](@($Context.Options.Values) | Select-Object -First 1)
    if (-not $url) { $url = Get-ToolSetting -Name 'updateUrl' }
    $overrideFile = [string]$env:GH_TOOL_UPDATE_FILE
    if (-not $overrideFile) {
        if (-not $url) {
            throw (New-ToolException -Message 'No update address is set.' -Hint 'Point it at the raw text of 01-constants.ps1 (or the bundled gh-tool.ps1): cfg updateUrl https://...')
        }
        if (-not (Test-IsAllowedUpdateUrl -Url $url)) {
            throw (New-ToolException -Message 'The update address must start with https://' -Hint 'Local test servers on 127.0.0.1 are also allowed.')
        }
    }

    $content = Get-UpdateVersionContent -Url $url
    if ($content -notmatch $UPDATE_VERSION_PATTERN) {
        throw (New-ToolException -Message 'That address does not contain a gh-tool version.' -Hint 'It must point at a file that defines $TOOL_VERSION.')
    }
    $latest = [version]$Matches['version']
    $current = [version]$TOOL_VERSION
    if ($latest -gt $current) {
        $apply = [bool](Get-OptionalProperty -InputObject $Context.Options -Name 'Apply')
        if (-not $apply) {
            Write-LogWarning "Version $latest is available (you have $current)."
            Write-LogInfo 'Run "up --apply" to download and replace the tool files. Accounts, settings and undo history are kept.'
            Complete-Step -Context $Context -Name $stepName -Detail "update available: $latest"
            return
        }
        Invoke-ToolSelfUpdate -Context $Context -LatestVersion $latest -StepName $stepName
        return
    }
    Complete-Step -Context $Context -Name $stepName -Detail "up to date ($current)"
}

function Request-UpdateCheck {
    param([string]$PlannedAction = '')
    if ($env:GH_TOOL_NO_UPDATE_CHECK -eq '1') { return }
    if ($PlannedAction -eq 'update') { return }
    if (-not (Test-CanPromptUser)) { return }

    $url = Get-ToolSetting -Name 'updateUrl'
    if (-not $url -or -not (Test-IsAllowedUpdateUrl -Url $url)) { return }

    $state = Read-ToolState
    $lastCheck = [string]$state.settings['lastUpdateCheck']
    if ($lastCheck) {
        try {
            $last = [datetime]::Parse($lastCheck, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind)
            # One automatic check per calendar day (local time). Explicit "up" ignores this.
            if ($last.ToLocalTime().Date -eq (Get-Date).Date) { return }
        }
        catch { }
    }
    $state.settings['lastUpdateCheck'] = (Get-Date).ToString('o')
    Save-ToolState -State $state

    try {
        Initialize-ProcessSettings
        $content = Get-UpdateVersionContent -Url $url
    }
    catch {
        Write-LogDebug "Update check skipped: $($_.Exception.Message)"
        return
    }
    if ($content -notmatch $UPDATE_VERSION_PATTERN) { return }
    $latest = [version]$Matches['version']
    $current = [version]$TOOL_VERSION
    if ($latest -le $current) { return }

    Write-Host ''
    Write-LogWarning "A newer version is available: $latest (you have $current)."
    $doUpdate = $true
    while ($true) {
        $answer = Read-Host 'Update now? [Y/n]'
        $text = ([string]$answer).Trim().ToLowerInvariant()
        if (-not $text -or $text -match '^(y|yes)$') { $doUpdate = $true; break }
        if ($text -match '^(n|no)$') { $doUpdate = $false; break }
        Write-Host '  Please answer y or n (press Enter for yes).' -ForegroundColor Yellow
    }
    if (-not $doUpdate) {
        Write-Host '  Skipped. Run "up --apply" whenever you want the update.' -ForegroundColor DarkGray
        return
    }
    try {
        $detail = Update-ToolFiles -LatestVersion $latest
        Write-LogSuccess "gh-tool $detail"
        Write-LogInfo 'The new version takes effect on the next run.'
    }
    catch {
        Write-LogWarning "Update failed: $($_.Exception.Message)"
        Write-LogInfo 'You can retry later with: up --apply'
    }
}
