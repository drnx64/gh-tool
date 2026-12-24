# ----------------------------------------------------------------------------
# GitHub accounts: PAT storage, listing, and switching
# ----------------------------------------------------------------------------
function Get-AccountsFilePath {
    if ($script:ToolDirectoryPath) { return (Join-Path $script:ToolDirectoryPath $ACCOUNTS_FILE_NAME) }
    if ($script:ToolEntryPath) { return (Join-Path (Split-Path -Parent -LiteralPath $script:ToolEntryPath) $ACCOUNTS_FILE_NAME) }
    throw (New-ToolException -Message 'The accounts file location could not be determined.' -Hint 'Run the tool from its file: .\gh-tool.ps1 -Accounts')
}

function ConvertTo-AccountEntry {
    param([Parameter(Mandatory)]$Entry)

    $id = [string](Get-OptionalProperty -InputObject $Entry -Name 'id')
    $login = [string](Get-OptionalProperty -InputObject $Entry -Name 'login')
    if (-not $login) { $login = $id }

    # A token that cannot be decrypted here (another Windows user, another OS) is kept as
    # stored so that saving the file never destroys it.
    $storedToken = [string](Get-OptionalProperty -InputObject $Entry -Name 'token')
    $plainToken = $storedToken
    $isUnreadable = $false
    try { $plainToken = Unprotect-StoredToken -Stored $storedToken }
    catch {
        Write-LogWarning "The PAT of '$id' could not be decrypted: $($_.Exception.Message)"
        $plainToken = ''
        $isUnreadable = $true
    }
    return [pscustomobject]@{
        id       = $id
        login    = $login
        token    = $plainToken
        storedToken = if ($isUnreadable) { $storedToken } else { '' }
        gitName  = [string](Get-OptionalProperty -InputObject $Entry -Name 'gitName')
        gitEmail = [string](Get-OptionalProperty -InputObject $Entry -Name 'gitEmail')
    }
}

function Get-AccountGitIdentity {
    param([Parameter(Mandatory)]$Account)

    $login = [string](Get-OptionalProperty -InputObject $Account -Name 'login')
    if (-not $login) { $login = [string](Get-OptionalProperty -InputObject $Account -Name 'id') }
    $name = [string](Get-OptionalProperty -InputObject $Account -Name 'gitName')
    $email = [string](Get-OptionalProperty -InputObject $Account -Name 'gitEmail')
    if (-not $name) { $name = $login }
    if (-not $email) { $email = "$($login.ToLowerInvariant())@users.noreply.github.com" }
    return [pscustomobject]@{ Name = $name; Email = $email }
}

function Get-AccountsConfig {
    $path = Get-AccountsFilePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }

    try {
        $parsed = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
    }
    catch {
        throw (New-ToolException -Message "The accounts file is not readable JSON: $path" -Hint 'Fix the JSON, or delete the file and run -Accounts to recreate it.' -Details @($_.Exception.Message))
    }
    if ($null -eq $parsed) { $parsed = [pscustomobject]@{} }

    $entries = @(Get-OptionalProperty -InputObject $parsed -Name 'accounts' | Where-Object { $null -ne $_ })
    return [pscustomobject]@{
        Path     = $path
        Default  = [string](Get-OptionalProperty -InputObject $parsed -Name 'default')
        Accounts = [object[]]@($entries | ForEach-Object { ConvertTo-AccountEntry -Entry $_ })
    }
}

function Save-AccountsConfig {
    param([Parameter(Mandatory)]$Config)

    $path = Get-AccountsFilePath
    $document = [pscustomobject]@{
        version = 1
        default = [string]$Config.Default
        accounts = [object[]]@($Config.Accounts | ForEach-Object {
                $keptToken = [string](Get-OptionalProperty -InputObject $_ -Name 'storedToken')
                [pscustomobject]@{
                    id       = [string]$_.id
                    login    = [string]$_.login
                    token    = if ($keptToken -and -not $_.token) { $keptToken } else { Protect-StoredToken -Token ([string]$_.token) }
                    gitName  = [string]$_.gitName
                    gitEmail = [string]$_.gitEmail
                }
            })
    }
    $json = ($document | ConvertTo-Json -Depth 5) + [Environment]::NewLine

    # Write beside the target and move it in, so an interrupted save cannot corrupt the file
    # that holds both PATs.
    $tempPath = "$path.tmp"
    [System.IO.File]::WriteAllText($tempPath, $json, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $tempPath -Destination $path -Force
    return $path
}

function New-SeedAccountsConfig {
    $accounts = [object[]]@($SEED_ACCOUNT_IDS | ForEach-Object {
            [pscustomobject]@{ id = $_; login = $_; token = ''; gitName = ''; gitEmail = '' }
        })
    return [pscustomobject]@{
        Path     = Get-AccountsFilePath
        Default  = ''
        Accounts = $accounts
    }
}

function Get-AccountEntry {
    param(
        [Parameter(Mandatory)]$Config,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Id
    )
    $match = @($Config.Accounts | Where-Object { $_.id -eq $Id }) | Select-Object -First 1
    if ($match) { return $match }

    $known = @($Config.Accounts | ForEach-Object { $_.id })
    $knownText = if ($known.Count -gt 0) { $known -join ', ' } else { 'none yet' }
    throw (New-ToolException -Message "Unknown account '$Id'." -Hint "Known accounts: $knownText. Add another with -Accounts -AddAccount <id>.")
}

function Test-IsClearAccountValue {
    param([string]$Value)
    return ($ACCOUNT_CLEAR_VALUES -contains [string]$Value)
}

function Read-PatFromPrompt {
    param([Parameter(Mandatory)][string]$AccountId)

    $path = Get-AccountsFilePath
    Write-Host ''
    Write-Host "Paste the GitHub PAT for '$AccountId'. Input is hidden and stored only in $path." -ForegroundColor Cyan
    Write-Host 'Classic token: repo scope. Fine-grained: Contents, Pull requests and Issues read/write.' -ForegroundColor DarkGray
    Write-Host 'Create one at https://github.com/settings/tokens' -ForegroundColor DarkGray

    try {
        $secure = Read-Host -Prompt 'Token' -AsSecureString
    }
    catch {
        throw (New-ToolException -Message 'The token could not be read from this terminal.' -Hint "Edit $path directly and set the token field for '$AccountId'." -Details @($_.Exception.Message))
    }
    if ($null -eq $secure -or $secure.Length -eq 0) {
        throw (New-ToolException -Message 'No token was entered.' -Hint "Edit $path directly, or run -Accounts -TokenFor $AccountId again.")
    }

    $pointer = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try { $plain = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer) }
    finally { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }

    $plain = ([string]$plain).Trim()
    if (-not $plain) {
        throw (New-ToolException -Message 'No token was entered.' -Hint "Edit $path directly, or run -Accounts -TokenFor $AccountId again.")
    }
    if ($plain.IndexOf(' ') -ge 0) {
        throw (New-ToolException -Message 'The pasted value contains a space, so it is not a PAT.' -Hint 'Copy the token again without surrounding spaces or quotes.')
    }
    return $plain
}

function Show-AccountList {
    param([Parameter(Mandatory)]$Config)

    Write-Host ''
    Write-SectionTitle 'GitHub Accounts'
    $accounts = @($Config.Accounts)
    if ($accounts.Count -eq 0) {
        Write-Host '  No accounts yet.' -ForegroundColor Yellow
    }

    for ($index = 0; $index -lt $accounts.Count; $index++) {
        $entry = $accounts[$index]
        $isActive = [bool]($Config.Default -and $entry.id -eq $Config.Default)
        $marker = if ($isActive) { '[*]' } else { '[ ]' }
        $pat = if (-not [string]::IsNullOrWhiteSpace($entry.token)) { 'PAT set' }
        elseif (Get-OptionalProperty -InputObject $entry -Name 'storedToken') { 'PAT locked' }
        else { 'PAT missing' }
        $identity = Get-AccountGitIdentity -Account $entry
        $identity = "$($identity.Name) <$($identity.Email)>"
        $color = if ($isActive) { 'Green' } else { 'Gray' }
        Write-Host ('  {0} {1,-16} {2,-12} {3}' -f $marker, $entry.id, $pat, $identity) -ForegroundColor $color
    }

    $activeLabel = if ($Config.Default) { $Config.Default } else { 'none' }
    Write-Host ''
    Write-Host ('  Active account  {0}' -f $activeLabel) -ForegroundColor Cyan
    Write-Host ('  Accounts file   {0}' -f $Config.Path) -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '  -TokenFor <id>               paste and store a PAT' -ForegroundColor DarkGray
    Write-Host '  -SetActive <id>              act as that account by default (none clears it)' -ForegroundColor DarkGray
    Write-Host '  -rename <old>=<new>          rename an account, keeping its PAT' -ForegroundColor DarkGray
    Write-Host '  -Verify                      confirm each PAT belongs to the account it is filed under' -ForegroundColor DarkGray
    Write-Host '  -Account <id>                act as that account for one run only' -ForegroundColor DarkGray
}

function Set-ActiveAccountAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $requested = [string]$Options.SetActive
    if (Test-IsClearAccountValue -Value $requested) {
        if (-not $Config.Default) { return 'already has no active account' }
        if ($Options.DryRun) { Write-LogDryRun "clear the active account (currently '$($Config.Default)')"; return 'active account cleared' }
        $Config.Default = ''
        $null = Save-AccountsConfig -Config $Config
        Write-LogSuccess 'No account is active now; pass -Account <id> to pick one per run.'
        return 'active account cleared'
    }

    $entry = Get-AccountEntry -Config $Config -Id $requested
    if ($Config.Default -eq $entry.id) { return "already active: '$($entry.id)'" }
    if ($Options.DryRun) { Write-LogDryRun "set the active account to '$($entry.id)'"; return "active account would be '$($entry.id)'" }

    $Config.Default = $entry.id
    $null = Save-AccountsConfig -Config $Config
    Write-LogSuccess "Active account is now '$($entry.id)'. Runs without -Account act as it."
    return "active account: $($entry.id)"
}

function Set-AccountTokenAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $entry = Get-AccountEntry -Config $Config -Id ([string]$Options.TokenFor)
    if ($Options.DryRun) {
        Write-LogDryRun "prompt for the PAT of '$($entry.id)'"
        return "would store a PAT for '$($entry.id)'"
    }

    $token = Read-PatFromPrompt -AccountId $entry.id
    $entry.token = $token
    if (-not $script:RedactSecrets.Contains($token)) { $script:RedactSecrets.Add($token) }
    $null = Save-AccountsConfig -Config $Config
    Write-LogSuccess "PAT stored for '$($entry.id)'. Confirm it with -Accounts -Verify."
    return "PAT stored for '$($entry.id)'"
}

function Add-AccountAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $id = [string]$Options.AddAccount
    if ($id -notmatch $ACCOUNT_ID_PATTERN) {
        throw (New-ToolException -Message "'$id' is not a valid account id." -Hint 'A GitHub login is 1-39 characters of letters, digits, and dashes: drnx64, chqrlzz-dev.')
    }
    if (@($Config.Accounts | Where-Object { $_.id -eq $id }).Count -gt 0) {
        throw (New-ToolException -Message "Account '$id' already exists." -Hint "Give it a PAT with -Accounts -TokenFor $id.")
    }
    if ($Options.DryRun) { Write-LogDryRun "add account '$id'"; return "would add account '$id'" }

    $Config.Accounts = [object[]](@($Config.Accounts) + [pscustomobject]@{ id = $id; login = $id; token = ''; gitName = ''; gitEmail = '' })
    $null = Save-AccountsConfig -Config $Config
    Write-LogSuccess "Account '$id' added."
    Write-LogInfo "Next: -Accounts -TokenFor $id"
    return "account '$id' added"
}

function Remove-AccountAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $entry = Get-AccountEntry -Config $Config -Id ([string]$Options.RemoveAccount)
    if ($Options.DryRun) {
        Write-LogDryRun "remove account '$($entry.id)' and its stored PAT"
        return "would remove account '$($entry.id)'"
    }

    $Config.Accounts = [object[]]@($Config.Accounts | Where-Object { $_.id -ne $entry.id })
    $wasActive = $Config.Default -eq $entry.id
    if ($wasActive) { $Config.Default = '' }
    $null = Save-AccountsConfig -Config $Config

    if ($wasActive) { Write-LogWarning "Account '$($entry.id)' removed; it was active, so no account is active now." }
    else { Write-LogSuccess "Account '$($entry.id)' removed, PAT included." }
    return "account '$($entry.id)' removed"
}

function Resolve-RenameArguments {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $value = [string]$Options.Rename
    $separator = $value.IndexOf('=')
    if ($separator -gt 0) {
        $currentId = $value.Substring(0, $separator)
        $newId = $value.Substring($separator + 1)
        if ($Options.Account -and [string]$Options.Account -ne $currentId) {
            throw (New-ToolException -Message "-Account names '$($Options.Account)' but -rename starts from '$currentId'." -Hint 'Use one form: -rename <old>=<new>, or -Account <old> -rename <new>.')
        }
        return @{ CurrentId = $currentId; NewId = $newId }
    }

    $currentId = if ($Options.Account) { [string]$Options.Account } else { [string]$Config.Default }
    if (-not $currentId) {
        throw (New-ToolException -Message 'No account to rename.' -Hint 'Either form works: -rename <old>=<new>, or -Account <old> -rename <new>.')
    }
    return @{ CurrentId = $currentId; NewId = $value }
}

function Rename-AccountAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $names = Resolve-RenameArguments -Options $Options -Config $Config
    $currentId = $names.CurrentId
    $newId = $names.NewId

    $entry = Get-AccountEntry -Config $Config -Id $currentId
    if ([string]::IsNullOrWhiteSpace($newId)) {
        throw (New-ToolException -Message 'The new account id is empty.' -Hint 'Use -rename <old>=<new>, for example -rename chqrlzz-dev=psychiotric-sudo.')
    }
    if ($newId -notmatch $ACCOUNT_ID_PATTERN) {
        throw (New-ToolException -Message "'$newId' is not a valid account id." -Hint 'A GitHub login is 1-39 characters of letters, digits, and dashes: drnx64, psychiotric-sudo.')
    }
    if ($newId -eq $entry.id) { return "already named '$newId'" }
    if (@($Config.Accounts | Where-Object { $_.id -eq $newId }).Count -gt 0) {
        throw (New-ToolException -Message "Account '$newId' already exists." -Hint 'Rename or remove that account first.')
    }
    if ($Options.DryRun) {
        Write-LogDryRun "rename account '$currentId' to '$newId'"
        return "would rename '$currentId' to '$newId'"
    }

    # The login only follows the id when it was merely a copy of it. A login that -Verify
    # corrected from the token is real information and stays put.
    $loginWasTheLabel = $entry.login -eq $entry.id
    $entry.id = $newId
    if ($loginWasTheLabel) { $entry.login = $newId }
    $wasActive = $Config.Default -eq $currentId
    if ($wasActive) { $Config.Default = $newId }
    $null = Save-AccountsConfig -Config $Config

    Write-LogSuccess "Account '$currentId' is now '$newId'. PAT kept."
    if ($wasActive) { Write-LogInfo "The active account followed the rename; -Account $newId now selects it." }
    if (-not $loginWasTheLabel) { Write-LogInfo "Login kept as '$($entry.login)'; confirm with -Accounts -Verify." }
    return "renamed '$currentId' to '$newId'"
}

function Get-TokenFacts {
    param([Parameter(Mandatory)][string]$Token)
    try {
        $response = Invoke-WebRequest -Uri "$GITHUB_API_BASE_URL/user" -Method Get -UseBasicParsing -ErrorAction Stop -TimeoutSec $GITHUB_API_TIMEOUT_SECONDS -Headers @{
            Authorization = "Bearer $Token"; 'User-Agent' = $USER_AGENT; Accept = 'application/vnd.github+json'
        }
    }
    catch { return '' }
    Update-GitHubRateLimit -Response $response
    $facts = [System.Collections.Generic.List[string]]::new()
    $scopes = [string]($response.Headers['X-OAuth-Scopes'] | Select-Object -First 1)
    if ($scopes) { $facts.Add("scopes: $scopes") }
    $expiry = [string]($response.Headers['github-authentication-token-expiration'] | Select-Object -First 1)
    if ($expiry) { $facts.Add("expires: $expiry") }
    if ($facts.Count -eq 0) { return '' }
    return '  (' + ($facts -join '; ') + ')'
}

function Test-AccountTokensAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $accounts = @($Config.Accounts)
    if ($accounts.Count -eq 0) { return 'no accounts to verify' }
    if ($Options.DryRun) {
        Write-LogDryRun "GET /user with each of the $($accounts.Count) stored PAT(s)"
        return 'would verify every stored PAT'
    }

    $okCount = 0
    $correctedCount = 0
    $failedCount = 0
    foreach ($entry in $accounts) {
        if ([string]::IsNullOrWhiteSpace($entry.token)) {
            Write-Host ("  [ ] {0,-16} no PAT stored" -f $entry.id) -ForegroundColor DarkGray
            continue
        }
        try {
            $user = Invoke-GitHubApi -Method 'Get' -Endpoint 'user' -Token $entry.token -Operation "Verifying the PAT for '$($entry.id)'"
            $login = [string]$user.login
            $tokenFacts = Get-TokenFacts -Token $entry.token
            if ($login -ne $entry.login) {
                $previousLogin = $entry.login
                $entry.login = $login
                $correctedCount++
                Write-LogWarning "'$($entry.id)': stored login '$previousLogin' corrected to '$login' - this PAT belongs to @$login."
            }
            $okCount++
            Write-Host ("  [ok] {0,-16} authenticated as @{1}{2}" -f $entry.id, $login, $tokenFacts) -ForegroundColor Green
        }
        catch {
            $failedCount++
            Write-Host ("  [x]  {0,-16} {1}" -f $entry.id, $_.Exception.Message) -ForegroundColor Red
        }
    }
    if ($correctedCount -gt 0) { $null = Save-AccountsConfig -Config $Config }

    $summary = "$okCount ok, $failedCount failed$(if ($correctedCount -gt 0) { ", $correctedCount login corrected" })"
    return $summary
}

function Invoke-AccountWorkflow {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )

    $stepName = 'GitHub accounts'
    Enter-Step -Report $Report -Name $stepName
    Initialize-ProcessSettings

    $config = Get-AccountsConfig
    if ($null -eq $config) {
        $config = New-SeedAccountsConfig
        if (-not $Options.DryRun) {
            $createdPath = Save-AccountsConfig -Config $config
            Write-LogInfo "Created $createdPath with starter accounts; add a PAT with -Accounts -TokenFor <id>."
        }
        else { Write-LogDryRun "create $ACCOUNTS_FILE_NAME with starter accounts" }
    }

    $detail = ''
    if ($Options.SetActive) { $detail = Set-ActiveAccountAction -Options $Options -Config $config }
    elseif ($Options.TokenFor) { $detail = Set-AccountTokenAction -Options $Options -Config $config }
    elseif ($Options.AddAccount) { $detail = Add-AccountAction -Options $Options -Config $config }
    elseif ($Options.RemoveAccount) { $detail = Remove-AccountAction -Options $Options -Config $config }
    elseif ($Options.Rename) { $detail = Rename-AccountAction -Options $Options -Config $config }
    elseif ($Options.Verify) { $detail = Test-AccountTokensAction -Options $Options -Config $config }
    else {
        Show-AccountList -Config $config
        $activeLabel = if ($config.Default) { $config.Default } else { 'none' }
        $detail = "$(@($config.Accounts).Count) account(s), active: $activeLabel"
    }

    $isMutation = [bool]($Options.SetActive -or $Options.TokenFor -or $Options.AddAccount -or $Options.RemoveAccount -or $Options.Rename)
    $outcome = if ($isMutation -and $Options.DryRun) { 'Planned' } else { 'Success' }
    Write-StepResult -Report $Report -Name $stepName -Outcome $outcome -Detail $detail
}
