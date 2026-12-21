# ----------------------------------------------------------------------------
# Per-repository settings (.gh-tool.json), pre-commit checks, and the large-file guard
# ----------------------------------------------------------------------------
# .gh-tool.json lives at the repository root and may hold:
#   { "mergeMethod": "squash",
#     "protectedBranches": ["main", "release"],
#     "maxFileMegabytes": 10,
#     "preCommit": ["npm test", "npm run lint"] }
# Repository settings win over the tool-wide settings of the cfg verb.
$REPOSITORY_CONFIG_FILE_NAME = '.gh-tool.json'
$DISCOURAGED_PATH_PATTERNS = @('(^|/)node_modules/', '(^|/)\.venv/', '(^|/)venv/', '(^|/)__pycache__/', '(^|/)\.vs/', '(^|/)bin/Debug/', '(^|/)obj/')
$BYTES_PER_MEGABYTE = 1048576
$script:RepositoryConfigCache = @{}

function Get-CurrentRepositoryRoot {
    $root = Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel')
    if ($root) { return [string]$root }
    return $null
}

function Read-RepositoryConfig {
    param([string]$Root)
    if (-not $Root) { return $null }
    if ($script:RepositoryConfigCache.ContainsKey($Root)) { return $script:RepositoryConfigCache[$Root] }

    $path = Join-Path $Root $REPOSITORY_CONFIG_FILE_NAME
    $config = $null
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        try { $config = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json }
        catch { throw (New-ToolException -Message "$REPOSITORY_CONFIG_FILE_NAME is not valid JSON: $($_.Exception.Message)" -Hint "Fix the file at $path.") }
    }
    $script:RepositoryConfigCache[$Root] = $config
    return $config
}

function Get-RepositoryConfigValue {
    param([Parameter(Mandatory)][string]$Name)
    $config = Read-RepositoryConfig -Root (Get-CurrentRepositoryRoot)
    if (-not $config) { return $null }
    return (Get-OptionalProperty -InputObject $config -Name $Name)
}

function Get-MaximumFileBytes {
    $configured = Get-RepositoryConfigValue -Name 'maxFileMegabytes'
    if (-not $configured) { $configured = Get-ToolSetting -Name 'maxFileMegabytes' }
    $megabytes = 0.0
    if (-not [double]::TryParse([string]$configured, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$megabytes) -or $megabytes -le 0) {
        $megabytes = 5.0
    }
    return [long]($megabytes * $BYTES_PER_MEGABYTE)
}

function Get-OversizedStagedFiles {
    param([Parameter(Mandatory)]$Context)
    $root = $Context.Repository.Root
    $limit = Get-MaximumFileBytes
    $staged = @((Invoke-GitCommand -Arguments @('diff', '--cached', '--name-only', '--diff-filter=ACMR') -WorkingDirectory $root).Output | Where-Object { $_ })
    $problems = [System.Collections.Generic.List[string]]::new()
    foreach ($file in $staged) {
        $normalized = ($file -replace '\\', '/').Trim('"')
        foreach ($pattern in $DISCOURAGED_PATH_PATTERNS) {
            if ($normalized -match $pattern) { $problems.Add("$normalized  (build or dependency folder)"); break }
        }
        $fullPath = Join-Path $root $normalized
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { continue }
        $size = ([System.IO.FileInfo]$fullPath).Length
        if ($size -gt $limit) { $problems.Add(('{0}  ({1:N1} MB, limit {2:N1} MB)' -f $normalized, ($size / $BYTES_PER_MEGABYTE), ($limit / $BYTES_PER_MEGABYTE))) }
    }
    return @($problems)
}

function Confirm-NoLargeFilesStaged {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.AllowLarge) { return }
    $problems = @(Get-OversizedStagedFiles -Context $Context)
    if ($problems.Count -eq 0) { return }
    throw (New-ToolException -Message "$($problems.Count) staged file(s) look too big or do not belong in git." -Hint 'Add them to .gitignore (ig node), unstage them (us <path>), or commit anyway with --allow-large.' -Details $problems)
}

function Get-PreCommitCommands {
    $configured = Get-RepositoryConfigValue -Name 'preCommit'
    if (-not $configured) { return @() }
    return @($configured | Where-Object { $_ } | ForEach-Object { [string]$_ })
}

function Get-CommandsFingerprint {
    param([Parameter(Mandatory)][string[]]$Commands)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes(($Commands -join "`n"))
    $hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
    return ([System.BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
}

function Confirm-PreCommitCommandsTrusted {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string[]]$Commands
    )
    # A cloned repository could ship any command in .gh-tool.json, so the user approves the exact list once.
    $key = Get-RepositoryKey -Repository $Context.Repository
    $fingerprint = Get-CommandsFingerprint -Commands $Commands
    $state = Read-ToolState
    if ($key -and $state.trustedChecks.ContainsKey($key) -and $state.trustedChecks[$key] -eq $fingerprint) { return }

    $description = "$REPOSITORY_CONFIG_FILE_NAME wants to run before every commit: " + ($Commands -join ' ; ')
    if (-not $Context.Options.Yes) {
        if (-not (Test-CanPromptUser)) {
            throw (New-ToolException -Message "Confirmation needed: $description" -Hint 'Approve it once in a terminal, or pass --yes, or skip with --skip-checks.')
        }
        Write-LogWarning $description
        $answer = Read-Host 'Trust and run these commands? [y/N]'
        if ($answer.Trim() -notmatch '^(y|yes)$') {
            throw (New-ToolException -Message 'Pre-commit checks were not approved.' -Hint 'Skip them with --skip-checks.')
        }
    }
    if ($key) {
        $state.trustedChecks[$key] = $fingerprint
        Save-ToolState -State $state
    }
}

function Invoke-PreCommitChecks {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.SkipChecks) { return }
    $commands = @(Get-PreCommitCommands)
    if ($commands.Count -eq 0) { return }

    if ($Context.Options.DryRun) {
        foreach ($command in $commands) { Write-LogDryRun "pre-commit check: $command" }
        return
    }
    Confirm-PreCommitCommandsTrusted -Context $Context -Commands $commands

    $shellPath = (Get-Process -Id $PID).Path
    foreach ($command in $commands) {
        Write-LogInfo "Check: $command"
        Push-Location -LiteralPath $Context.Repository.Root
        try {
            & $shellPath -NoProfile -Command $command
            $exitCode = $LASTEXITCODE
        }
        finally { Pop-Location }
        if ($exitCode -ne 0) {
            throw (New-ToolException -Message "Pre-commit check failed (exit $exitCode): $command" -Hint 'Fix it and try again, or skip the checks once with --skip-checks.')
        }
    }
}
