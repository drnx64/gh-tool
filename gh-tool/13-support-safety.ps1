# ----------------------------------------------------------------------------
# Support: state file, settings, token encryption, confirmations, secret scan, smart defaults
# ----------------------------------------------------------------------------
function Get-ToolDirectory {
    if ($script:ToolDirectoryPath) { return $script:ToolDirectoryPath }
    if ($script:ToolEntryPath) { return (Split-Path -Parent -LiteralPath $script:ToolEntryPath) }
    return (Get-Location).ProviderPath
}

function Get-ToolStatePath {
    return (Join-Path (Get-ToolDirectory) $STATE_FILE_NAME)
}

function ConvertTo-PlainTable {
    param([AllowNull()]$InputObject)
    $table = @{}
    if ($null -eq $InputObject) { return $table }
    foreach ($property in $InputObject.PSObject.Properties) { $table[$property.Name] = $property.Value }
    return $table
}

function Read-ToolState {
    $state = @{ pins = @{}; settings = @{}; branchCache = @{}; trustedChecks = @{} }
    $path = Get-ToolStatePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $state }

    try {
        $parsed = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
        foreach ($section in @('pins', 'settings', 'branchCache', 'trustedChecks')) {
            $state[$section] = ConvertTo-PlainTable -InputObject (Get-OptionalProperty -InputObject $parsed -Name $section)
        }
    }
    catch {
        Write-LogWarning "Ignoring unreadable ${STATE_FILE_NAME}: $($_.Exception.Message)"
    }
    return $state
}

function Save-ToolState {
    param([Parameter(Mandatory)][hashtable]$State)
    $path = Get-ToolStatePath
    $document = [ordered]@{
        version     = 1
        pins        = $State.pins
        settings    = $State.settings
        branchCache = $State.branchCache
        trustedChecks = $State.trustedChecks
    }
    $tempPath = "$path.tmp"
    [System.IO.File]::WriteAllText($tempPath, (($document | ConvertTo-Json -Depth 6) + [Environment]::NewLine), [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $tempPath -Destination $path -Force
}

function Get-ToolSetting {
    param([Parameter(Mandatory)][string]$Name)
    $state = Read-ToolState
    if ($state.settings.ContainsKey($Name) -and "$($state.settings[$Name])") { return [string]$state.settings[$Name] }
    return [string]$TOOL_SETTING_DEFAULTS[$Name]
}

function Get-EffectiveMergeMethod {
    param([Parameter(Mandatory)]$Options)
    if ($Options.MergeMethod) { return [string]$Options.MergeMethod }
    $repositoryChoice = [string](Get-RepositoryConfigValue -Name 'mergeMethod')
    if ($repositoryChoice -in @('merge', 'squash', 'rebase')) { return $repositoryChoice }
    $configured = Get-ToolSetting -Name 'mergeMethod'
    if ($configured -in @('merge', 'squash', 'rebase')) { return $configured }
    return 'merge'
}

function Get-ProtectedBranchNames {
    param([Parameter(Mandatory)]$Repository)
    $names = [System.Collections.Generic.List[string]]::new()
    $repositoryBranches = Get-RepositoryConfigValue -Name 'protectedBranches'
    $configuredBranches = if ($repositoryBranches) { @($repositoryBranches) -join ',' } else { Get-ToolSetting -Name 'protectedBranches' }
    foreach ($name in ($configuredBranches -split '[,\s]+')) {
        if ($name) { $names.Add($name) }
    }
    if ($Repository.DefaultBranch -and -not $names.Contains($Repository.DefaultBranch)) { $names.Add($Repository.DefaultBranch) }
    return @($names)
}

function Get-RepositoryKey {
    param([Parameter(Mandatory)]$Repository)
    if ($Repository.Owner -and $Repository.Name) { return ('{0}/{1}' -f $Repository.Owner, $Repository.Name).ToLowerInvariant() }
    if ($Repository.Root) { return ([string]$Repository.Root).ToLowerInvariant() }
    return $null
}

function Find-AccountForRepositoryOwner {
    param(
        [AllowNull()]$Config,
        [AllowNull()][AllowEmptyString()][string]$Owner
    )
    if ($null -eq $Config -or [string]::IsNullOrWhiteSpace($Owner)) { return $null }
    $wanted = $Owner.ToLowerInvariant()
    return (@($Config.Accounts | Where-Object {
                ([string]$_.id).ToLowerInvariant() -eq $wanted -or ([string]$_.login).ToLowerInvariant() -eq $wanted
            }) | Select-Object -First 1)
}

function Resolve-RequestedAccountId {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Repository
    )
    if ($Options.Account) { return [string]$Options.Account }

    $key = Get-RepositoryKey -Repository $Repository
    $state = if ($key) { Read-ToolState } else { $null }
    if ($key -and $state.pins.ContainsKey($key)) {
        $pinned = [string]$state.pins[$key]
        $config = Get-AccountsConfig
        if (-not $config -or @($config.Accounts | Where-Object { $_.id -eq $pinned }).Count -eq 0) {
            Write-LogWarning "This repository is pinned to account '$pinned', which no longer exists. Unpin with: ap none"
            return $null
        }
        Write-LogDebug "Using the account '$pinned' pinned to $key"
        return $pinned
    }

    $config = Get-AccountsConfig
    $ownerAccount = Find-AccountForRepositoryOwner -Config $config -Owner ([string]$Repository.Owner)
    if ($ownerAccount) {
        $defaultId = if ($config) { [string]$config.Default } else { '' }
        if (-not $defaultId -or $defaultId -ne [string]$ownerAccount.id) {
            Write-LogInfo "Using account '$($ownerAccount.id)' because it matches repository owner '$($Repository.Owner)'."
        }
        return [string]$ownerAccount.id
    }
    if ($config -and $config.Default -and $Repository.Owner) {
        $defaultAccount = @($config.Accounts | Where-Object { $_.id -eq $config.Default }) | Select-Object -First 1
        if ($defaultAccount) {
            $owner = ([string]$Repository.Owner).ToLowerInvariant()
            $identities = @(([string]$defaultAccount.id).ToLowerInvariant(), ([string]$defaultAccount.login).ToLowerInvariant())
            if ($identities -notcontains $owner) {
                Write-LogWarning "Repository owner '$($Repository.Owner)' does not match active account '$($defaultAccount.id)'; pass -Account <id> or pin with 'ap <id>' if this repo needs another account."
            }
        }
    }
    return $null
}

# --- token encryption (Windows DPAPI: only the same Windows user on the same machine can decrypt) ---
function Protect-StoredToken {
    param([AllowEmptyString()][string]$Token)
    if ([string]::IsNullOrEmpty($Token)) { return '' }
    if ($Token.StartsWith($TOKEN_ENCRYPTED_PREFIX)) { return $Token }
    if (-not (Test-IsWindowsPlatform)) { return $Token }
    try {
        $secure = ConvertTo-SecureString -String $Token -AsPlainText -Force
        return $TOKEN_ENCRYPTED_PREFIX + (ConvertFrom-SecureString -SecureString $secure)
    }
    catch {
        Write-LogWarning "A token could not be encrypted, so it stays in plain text: $($_.Exception.Message)"
        return $Token
    }
}

function Unprotect-StoredToken {
    param([AllowEmptyString()][string]$Stored)
    if ([string]::IsNullOrEmpty($Stored) -or -not $Stored.StartsWith($TOKEN_ENCRYPTED_PREFIX)) { return $Stored }
    if (-not (Test-IsWindowsPlatform)) {
        throw (New-ToolException -Message 'A stored PAT is Windows-encrypted and cannot be read on this platform.' -Hint 'Re-enter it here with: at <id>')
    }
    $pointer = [IntPtr]::Zero
    try {
        $secure = ConvertTo-SecureString -String $Stored.Substring($TOKEN_ENCRYPTED_PREFIX.Length)
        $pointer = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
        return [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)
    }
    catch {
        throw (New-ToolException -Message 'A stored PAT could not be decrypted.' -Hint 'It was encrypted by another Windows user or machine. Re-enter it with: at <id>' -Details @($_.Exception.Message))
    }
    finally {
        if ($pointer -ne [IntPtr]::Zero) { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
    }
}

# --- confirmations ---
function Confirm-DestructiveAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)][string]$Description,
        [string]$ConfirmationText = 'yes'
    )
    if ($Options.DryRun -or $Options.Yes) { return }

    if (-not (Test-CanPromptUser)) {
        throw (New-ToolException -Message "Confirmation needed: $Description" -Hint 'Run it again with --yes to confirm without a prompt.')
    }
    Write-LogWarning $Description
    $answer = Read-Host "Type '$ConfirmationText' to continue"
    if ($answer.Trim() -ne $ConfirmationText) {
        throw (New-ToolException -Message 'Cancelled. Nothing was changed.')
    }
}

# --- secret scan ---
$SECRET_CONTENT_RULES = @(
    @{ Name = 'GitHub token';        Pattern = '\bgh[pousr]_[A-Za-z0-9]{30,}\b' }
    @{ Name = 'GitHub fine-grained token'; Pattern = '\bgithub_pat_[A-Za-z0-9_]{22,}\b' }
    @{ Name = 'AWS access key id';   Pattern = '\b(?:AKIA|ASIA)[0-9A-Z]{16}\b' }
    @{ Name = 'Private key block';   Pattern = '-----BEGIN (?:RSA |EC |DSA |OPENSSH |PGP |ENCRYPTED )?PRIVATE KEY' }
    @{ Name = 'Slack token';         Pattern = '\bxox[abposr]-[A-Za-z0-9-]{10,}\b' }
    @{ Name = 'Google API key';      Pattern = '\bAIza[0-9A-Za-z_-]{35}\b' }
    @{ Name = 'Stripe live key';     Pattern = '\b[sr]k_live_[0-9A-Za-z]{16,}\b' }
    @{ Name = 'npm token';           Pattern = '\bnpm_[A-Za-z0-9]{36}\b' }
)
$SECRET_ASSIGNMENT_PATTERN = '(?i)\b(?:api[_-]?key|secret|token|passwd|password|private[_-]?key)\b["'']?\s*[:=]\s*["''](?<value>[^"''\s]{20,})["'']'
$SECRET_PLACEHOLDER_PATTERN = '(?i)example|your|xxxx|changeme|placeholder|sample|dummy|\*\*\*|<.+>|\$\{|%\w+%'
$SECRET_PATH_RULES = @(
    @{ Name = 'environment file';   Pattern = '(^|/)\.env(\.[^/]+)?$'; Exempt = '\.(example|sample|template|dist)$' }
    @{ Name = 'gh-tool account file'; Pattern = '(^|/)gh-accounts\.json$'; Exempt = $null }
    @{ Name = 'gh-tool account backup'; Pattern = '(^|/)gh-accounts\.backup\.json$'; Exempt = $null }
    @{ Name = 'private key file';   Pattern = '(^|/)(id_rsa|id_ed25519|id_ecdsa)$|\.(pem|pfx|p12|key)$'; Exempt = $null }
)

function Format-SecretSnippet {
    param([Parameter(Mandatory)][string]$Value)
    if ($Value.Length -le 8) { return '********' }
    return $Value.Substring(0, 4) + '****' + $Value.Substring($Value.Length - 2)
}

function Test-LooksLikeRealSecretValue {
    param([Parameter(Mandatory)][string]$Value)
    if ($Value -match $SECRET_PLACEHOLDER_PATTERN) { return $false }
    return ($Value -match '[A-Za-z]') -and ($Value -match '[0-9]')
}

function Find-SecretsInLine {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Line)
    $found = [System.Collections.Generic.List[object]]::new()
    foreach ($rule in $SECRET_CONTENT_RULES) {
        $match = [regex]::Match($Line, $rule.Pattern)
        if ($match.Success) { $found.Add(@{ Rule = $rule.Name; Snippet = Format-SecretSnippet -Value $match.Value }) }
    }
    $assignment = [regex]::Match($Line, $SECRET_ASSIGNMENT_PATTERN)
    if ($assignment.Success -and (Test-LooksLikeRealSecretValue -Value $assignment.Groups['value'].Value)) {
        $found.Add(@{ Rule = 'Hard-coded credential'; Snippet = Format-SecretSnippet -Value $assignment.Groups['value'].Value })
    }
    return @($found)
}

function Find-SecretsInDiff {
    param([AllowEmptyCollection()][string[]]$DiffLines = @())
    $findings = [System.Collections.Generic.List[object]]::new()
    $currentFile = ''
    $lineNumber = 0
    foreach ($line in @($DiffLines)) {
        if ($line.StartsWith('+++ ')) {
            $currentFile = ($line.Substring(4) -replace '^b/', '').Trim('"')
            continue
        }
        if ($line -match '^@@ -\d+(?:,\d+)? \+(\d+)') { $lineNumber = [int]$Matches[1] - 1; continue }
        if ($line.StartsWith('+')) {
            $lineNumber++
            foreach ($hit in (Find-SecretsInLine -Line $line.Substring(1))) {
                $findings.Add([pscustomobject]@{ File = $currentFile; Line = $lineNumber; Rule = $hit.Rule; Snippet = $hit.Snippet })
            }
        }
        elseif (-not $line.StartsWith('-')) { $lineNumber++ }
    }
    return @($findings)
}

function Find-SecretPaths {
    param([AllowEmptyCollection()][string[]]$Paths = @())
    $findings = [System.Collections.Generic.List[object]]::new()
    foreach ($path in @($Paths)) {
        if (-not $path) { continue }
        $normalized = $path -replace '\\', '/'
        foreach ($rule in $SECRET_PATH_RULES) {
            if ($normalized -notmatch $rule.Pattern) { continue }
            if ($rule.Exempt -and $normalized -match $rule.Exempt) { continue }
            $findings.Add([pscustomobject]@{ File = $normalized; Line = 0; Rule = "$($rule.Name) staged"; Snippet = '' })
        }
    }
    return @($findings)
}

function Get-SecretFindings {
    param(
        [Parameter(Mandatory)]$Context,
        [ValidateSet('staged', 'worktree')][string]$Mode = 'staged'
    )
    $root = $Context.Repository.Root
    $findings = [System.Collections.Generic.List[object]]::new()

    if ($Mode -eq 'staged') {
        $paths = (Invoke-GitCommand -Arguments @('diff', '--cached', '--name-only', '--diff-filter=ACMR') -WorkingDirectory $root).Output
        $diff = (Invoke-GitCommand -Arguments @('diff', '--cached', '-U0', '--no-color', '--no-ext-diff') -WorkingDirectory $root).Output
    }
    else {
        $hasHead = (Invoke-GitCommand -Arguments @('rev-parse', '--verify', '--quiet', 'HEAD') -WorkingDirectory $root).ExitCode -eq 0
        $headRef = if ($hasHead) { 'HEAD' } else { '4b825dc642cb6eb9a060e54bf8d69288fbee4904' }
        $tracked = (Invoke-GitCommand -Arguments @('diff', '--name-only', $headRef) -WorkingDirectory $root).Output
        $untracked = (Invoke-GitCommand -Arguments @('ls-files', '--others', '--exclude-standard') -WorkingDirectory $root).Output
        $paths = @($tracked) + @($untracked)
        $diff = (Invoke-GitCommand -Arguments @('diff', $headRef, '-U0', '--no-color', '--no-ext-diff') -WorkingDirectory $root).Output
        foreach ($file in @($untracked)) {
            $fullPath = Join-Path $root $file
            $info = Get-Item -LiteralPath $fullPath -ErrorAction SilentlyContinue
            if (-not $info -or $info.PSIsContainer -or $info.Length -gt 1MB) { continue }
            $lineNumber = 0
            foreach ($text in [System.IO.File]::ReadLines($fullPath)) {
                $lineNumber++
                foreach ($hit in (Find-SecretsInLine -Line $text)) {
                    $findings.Add([pscustomobject]@{ File = $file; Line = $lineNumber; Rule = $hit.Rule; Snippet = $hit.Snippet })
                }
            }
        }
    }
    foreach ($item in (Find-SecretPaths -Paths @($paths))) { $findings.Add($item) }
    foreach ($item in (Find-SecretsInDiff -DiffLines @($diff))) { $findings.Add($item) }
    return @($findings)
}

function Confirm-NoSecretsStaged {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.DryRun) { return }

    $findings = @(Get-SecretFindings -Context $Context -Mode 'staged')
    if ($findings.Count -eq 0) { return }

    $details = @($findings | Select-Object -First 8 | ForEach-Object {
            $where = if ($_.Line -gt 0) { "$($_.File):$($_.Line)" } else { $_.File }
            "$where  $($_.Rule) $($_.Snippet)".TrimEnd()
        })
    if ($Context.Options.AllowSecrets) {
        Write-LogWarning "Committing despite $($findings.Count) possible secret(s) because of --allow-secrets."
        return
    }
    throw (New-ToolException -Message "Possible secret(s) staged ($($findings.Count)). The commit was not made." -Hint 'Remove them (unstage with: us <file>), or add --allow-secrets if they are fake. Rotate any real token that was exposed.' -Details $details)
}

# --- smart defaults: commit message, type, branch name ---
$AUTO_TYPE_RULES = @(
    @{ Type = 'fix';      Words = 'fix|fixes|fixed|bug|bugfix|hotfix|patch|resolve|resolves|repair' }
    @{ Type = 'feat';     Words = 'add|adds|added|new|create|implement|introduce|feature|support' }
    @{ Type = 'docs';     Words = 'doc|docs|document|readme|changelog' }
    @{ Type = 'test';     Words = 'test|tests|testing|spec|specs' }
    @{ Type = 'refactor'; Words = 'refactor|restructure|rename|move|simplify|cleanup|clean|tidy|extract|reorganize' }
    @{ Type = 'perf';     Words = 'perf|optimize|optimise|speed|faster' }
    @{ Type = 'style';    Words = 'style|format|lint|prettify|whitespace' }
    @{ Type = 'build';    Words = 'build|bump|upgrade|deps|dependency|dependencies|package' }
    @{ Type = 'ci';       Words = 'ci|workflow|workflows|pipeline|actions' }
    @{ Type = 'revert';   Words = 'revert|rollback' }
    @{ Type = 'chore';    Words = 'chore|update|updates|change|tweak|adjust|misc|wip|remove|delete|drop' }
)

function Get-InferredCommitType {
    param([AllowEmptyString()][string]$Message = '')
    $firstWord = (($Message.Trim() -split '\s+')[0]).ToLowerInvariant() -replace '[^a-z]', ''
    if (-not $firstWord) { return $null }
    foreach ($rule in $AUTO_TYPE_RULES) {
        if ($firstWord -match "^(?:$($rule.Words))$") { return $rule.Type }
    }
    return $null
}

function Get-InferredCommitTypeFromPaths {
    param([AllowEmptyCollection()][string[]]$Paths = @())
    $items = @($Paths | Where-Object { $_ } | ForEach-Object { ($_ -replace '\\', '/').ToLowerInvariant() })
    if ($items.Count -eq 0) { return $null }
    if (@($items | Where-Object { $_ -notmatch '\.(md|markdown|txt|rst)$|^docs?/' }).Count -eq 0) { return 'docs' }
    if (@($items | Where-Object { $_ -notmatch '(^|/)(tests?|__tests__|spec)/|\.(test|spec)\.' }).Count -eq 0) { return 'test' }
    if (@($items | Where-Object { $_ -notmatch '^\.github/workflows/' }).Count -eq 0) { return 'ci' }
    if (@($items | Where-Object { $_ -notmatch '(^|/)(package(-lock)?\.json|yarn\.lock|pnpm-lock\.yaml|requirements\.txt|go\.(mod|sum)|cargo\.(toml|lock))$' }).Count -eq 0) { return 'build' }
    return $null
}

function Remove-RedundantTypeWord {
    param(
        [Parameter(Mandatory)][string]$Subject,
        [Parameter(Mandatory)][string]$Type
    )
    $stripped = $Subject -replace "(?i)^$([regex]::Escape($Type))(?:s|es|ed)?\s+", ''
    if ($stripped -and $stripped -ne $Subject) { return $stripped }
    return $Subject
}

function Test-MessageHasConventionalType {
    param([AllowEmptyString()][string]$Message = '')
    $headline = ($Message -split "`r?`n")[0]
    if ($headline -notmatch $CONVENTIONAL_SUBJECT_PATTERN) { return $false }
    try { Resolve-CommitType -Value $Matches['type'] | Out-Null; return $true }
    catch { return $false }
}

function Resolve-AutomaticMessage {
    param([Parameter(Mandatory)]$Options)
    if (-not $Options.AutoMessage -or $Options.Message -or $Options.Amend) { return }
    if ((Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree')) -ne 'true') { return }

    $result = Invoke-GitCommand -Arguments @('status', '--porcelain=v1')
    $entries = @(ConvertFrom-PorcelainEntries -Lines @($result.Output))
    if ($entries.Count -eq 0) {
        throw (New-ToolException -Message 'Nothing to commit: the working tree is clean.')
    }

    $suggestion = Get-SuggestedCommitMessage -Entries $entries
    $root = Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel')
    $latest = if ($root) { Get-LatestVersionNumber -Root $root } else { $null }
    $versionText = if ($latest) { [string]$latest.Full } else { '0.0.1' }
    $Options.Message = "$($suggestion.Message)`n`nv$versionText`n`nwhy:`n- record the current working tree changes"
    if ($suggestion.Scope -and -not $Options.Scope -and $Options.AutoType) { $Options.Scope = $suggestion.Scope }
}

function New-BranchNameFromMessage {
    param([Parameter(Mandatory)][string]$Message)
    $subject = ($Message -split "`r?`n")[0]
    $type = 'chore'
    $text = $subject
    if ($subject -match $CONVENTIONAL_SUBJECT_PATTERN) {
        $matchedType = $Matches['type']
        $matchedSubject = $Matches['subject']
        try { $type = Resolve-CommitType -Value $matchedType; $text = $matchedSubject }
        catch { $type = 'chore' }
    }

    $slug = ($text.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    if ($slug.Length -gt 40) {
        $slug = $slug.Substring(0, 40)
        $cut = $slug.LastIndexOf('-')
        if ($cut -gt 15) { $slug = $slug.Substring(0, $cut) }
        $slug = $slug.Trim('-')
    }
    if (-not $slug) { $slug = Get-Date -Format 'yyyyMMdd-HHmm' }
    return "$type/$slug"
}

function Resolve-AutomaticBranch {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Repository
    )
    if (-not $Options.AutoBranch -or $Options.Branch) { return }
    if ($Repository.CurrentBranch -and $Repository.CurrentBranch -ne $Repository.DefaultBranch) { return }

    $status = Invoke-GitCommand -Arguments @('status', '--porcelain=v1') -WorkingDirectory $Repository.Root
    if (@($status.Output).Count -eq 0) {
        throw (New-ToolException -Message "Nothing to ship: the working tree is clean on '$($Repository.DisplayBranch)'." -Hint 'Make a change first, or name an existing branch with --branch.')
    }
    if (-not $Options.Message) { return }

    $baseName = New-BranchNameFromMessage -Message $Options.Message
    $candidate = $baseName
    $suffix = 2
    while ((Test-GitRefExists -Ref "refs/heads/$candidate" -Root $Repository.Root) -or
        ($Repository.RemoteName -and (Test-GitRefExists -Ref "refs/remotes/$($Repository.RemoteName)/$candidate" -Root $Repository.Root))) {
        $candidate = "$baseName-$suffix"
        $suffix++
    }
    Write-LogInfo "On '$($Repository.DisplayBranch)', so the work goes to a new branch: $candidate"
    $Options.Branch = $candidate
}
