# ----------------------------------------------------------------------------
# ab: password-encrypted backup and restore of gh-accounts.json
# ----------------------------------------------------------------------------
# The backup is a JSON envelope holding AES-256-CBC ciphertext. The key comes from
# PBKDF2 (Rfc2898DeriveBytes) over the password and a random salt. Tokens that are
# readable on this machine are stored inside the encrypted payload as plain text so
# the backup can be restored on another machine; Save-AccountsConfig re-protects them
# with the local platform encryption on restore.

function Resolve-AccountBackupPath {
    param([AllowEmptyString()][string]$Path = '')
    if (-not $Path) { return (Join-Path (Get-ToolDirectory) $ACCOUNTS_BACKUP_FILE_NAME) }
    $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    if (Test-Path -LiteralPath $resolved -PathType Container) {
        return (Join-Path $resolved $ACCOUNTS_BACKUP_FILE_NAME)
    }
    return $resolved
}

function ConvertFrom-BackupSecureString {
    param([Parameter(Mandatory)][System.Security.SecureString]$Secure)
    $pointer = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
    try { return [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer) }
    finally { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
}

function Read-AccountBackupPassword {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [switch]$Confirm
    )
    $override = [string]$env:GH_TOOL_BACKUP_PASSWORD
    if ($override) {
        if ($override.Length -lt 8) {
            throw (New-ToolException -Message 'The backup password must be at least 8 characters.' -Hint 'This environment variable is a testing seam; unset it for normal use.')
        }
        return $override
    }
    if (-not (Test-CanPromptUser)) {
        throw (New-ToolException -Message 'A backup password is needed.' -Hint 'Run this in an interactive terminal. Automation can set GH_TOOL_BACKUP_PASSWORD.')
    }
    $plain = ''
    try {
        $secure = Read-Host -Prompt "  $Prompt" -AsSecureString
        if ($null -ne $secure -and $secure.Length -gt 0) { $plain = ConvertFrom-BackupSecureString -Secure $secure }
    }
    catch {
        throw (New-ToolException -Message 'The backup password could not be read from this terminal.' -Details @($_.Exception.Message))
    }
    if ($plain.Length -lt 8) {
        throw (New-ToolException -Message 'The backup password must be at least 8 characters.' -Hint 'Use a longer password; it protects every token in the backup.')
    }
    if ($Confirm) {
        $again = ''
        try {
            $second = Read-Host -Prompt '  Repeat the password' -AsSecureString
            if ($null -ne $second -and $second.Length -gt 0) { $again = ConvertFrom-BackupSecureString -Secure $second }
        }
        catch {
            throw (New-ToolException -Message 'The backup password could not be read from this terminal.' -Details @($_.Exception.Message))
        }
        if ($again -ne $plain) {
            throw (New-ToolException -Message 'The passwords did not match. Nothing was written.')
        }
    }
    return $plain
}

function Get-AccountBackupKey {
    param(
        [Parameter(Mandatory)][string]$Password,
        [Parameter(Mandatory)][byte[]]$Salt,
        [Parameter(Mandatory)][int]$Iterations
    )
    $derive = New-Object System.Security.Cryptography.Rfc2898DeriveBytes($Password, $Salt, $Iterations)
    try { return $derive.GetBytes(32) }
    finally { $derive.Dispose() }
}

function Protect-AccountBackupText {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$PlainText,
        [Parameter(Mandatory)][string]$Password
    )
    $salt = New-Object byte[] 16
    $iv = New-Object byte[] 16
    $random = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $random.GetBytes($salt)
        $random.GetBytes($iv)
    }
    finally { $random.Dispose() }

    $key = Get-AccountBackupKey -Password $Password -Salt $salt -Iterations $ACCOUNTS_BACKUP_ITERATIONS
    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.KeySize = 256
        $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC
        $aes.Padding = [System.Security.Cryptography.PaddingMode]::PKCS7
        $aes.Key = $key
        $aes.IV = $iv
        $encryptor = $aes.CreateEncryptor()
        try {
            $plainBytes = [System.Text.Encoding]::UTF8.GetBytes($PlainText)
            $cipherBytes = $encryptor.TransformFinalBlock($plainBytes, 0, $plainBytes.Length)
        }
        finally { $encryptor.Dispose() }
    }
    finally { $aes.Dispose() }

    return [pscustomobject]@{
        Iterations = $ACCOUNTS_BACKUP_ITERATIONS
        Salt       = [Convert]::ToBase64String($salt)
        Iv         = [Convert]::ToBase64String($iv)
        Ciphertext = [Convert]::ToBase64String($cipherBytes)
    }
}

function Unprotect-AccountBackupText {
    param(
        [Parameter(Mandatory)]$Envelope,
        [Parameter(Mandatory)][string]$Password
    )
    try {
        $iterations = [int](Get-OptionalProperty -InputObject $Envelope -Name 'iterations')
        $salt = [Convert]::FromBase64String([string](Get-OptionalProperty -InputObject $Envelope -Name 'salt'))
        $iv = [Convert]::FromBase64String([string](Get-OptionalProperty -InputObject $Envelope -Name 'iv'))
        $cipherBytes = [Convert]::FromBase64String([string](Get-OptionalProperty -InputObject $Envelope -Name 'ciphertext'))
    }
    catch {
        throw (New-ToolException -Message 'The backup file is missing its encryption fields.' -Hint 'Point ab restore at a file created by ab.')
    }
    if ($iterations -lt 1000 -or $salt.Length -lt 8 -or $iv.Length -ne 16 -or $cipherBytes.Length -eq 0) {
        throw (New-ToolException -Message 'The backup file has invalid encryption fields.' -Hint 'Point ab restore at a file created by ab.')
    }

    $key = Get-AccountBackupKey -Password $Password -Salt $salt -Iterations $iterations
    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.KeySize = 256
        $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC
        $aes.Padding = [System.Security.Cryptography.PaddingMode]::PKCS7
        $aes.Key = $key
        $aes.IV = $iv
        $decryptor = $aes.CreateDecryptor()
        try {
            $plainBytes = $decryptor.TransformFinalBlock($cipherBytes, 0, $cipherBytes.Length)
            return [System.Text.Encoding]::UTF8.GetString($plainBytes)
        }
        finally { $decryptor.Dispose() }
    }
    catch {
        throw (New-ToolException -Message 'The backup could not be decrypted.' -Hint 'Check the password. The file may also be damaged.')
    }
    finally { $aes.Dispose() }
}

function ConvertTo-AccountBackupJson {
    param([Parameter(Mandatory)]$Config)
    $accounts = @($Config.Accounts | ForEach-Object {
            $token = [string]$_.token
            if (-not $token) {
                $stored = [string](Get-OptionalProperty -InputObject $_ -Name 'storedToken')
                if ($stored) {
                    Write-LogWarning "The PAT of '$($_.id)' is locked to this user or machine; it is kept as-is and can only be restored where it was created."
                    $token = $stored
                }
            }
            [ordered]@{
                id       = [string]$_.id
                login    = [string]$_.login
                token    = $token
                gitName  = [string]$_.gitName
                gitEmail = [string]$_.gitEmail
            }
        })
    $document = [ordered]@{
        version  = 1
        default  = [string]$Config.Default
        accounts = @($accounts)
    }
    return ($document | ConvertTo-Json -Depth 5)
}

function New-AccountBackup {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$StepName)
    $sourcePath = Get-AccountsFilePath
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw (New-ToolException -Message "There is no $ACCOUNTS_FILE_NAME yet." -Hint 'Add an account first with aa and at, or run ac.')
    }
    if ($Context.Options.DryRun) {
        Write-LogDryRun "encrypt $sourcePath into $Path with a password"
        Complete-Step -Context $Context -Name $StepName -Detail "would create an encrypted backup at $Path"
        return
    }

    $config = Get-AccountsConfig
    if (-not $config) {
        throw (New-ToolException -Message "There is no $ACCOUNTS_FILE_NAME yet." -Hint 'Add an account first with aa and at, or run ac.')
    }
    $password = Read-AccountBackupPassword -Prompt 'Backup password (8+ characters)' -Confirm
    $plainText = ConvertTo-AccountBackupJson -Config $config
    $protected = Protect-AccountBackupText -PlainText $plainText -Password $password
    $document = [ordered]@{
        format     = $ACCOUNTS_BACKUP_FORMAT
        version    = 1
        createdAt  = (Get-Date).ToUniversalTime().ToString('o')
        iterations = $protected.Iterations
        salt       = $protected.Salt
        iv         = $protected.Iv
        ciphertext = $protected.Ciphertext
    }
    $json = ($document | ConvertTo-Json -Depth 5) + [Environment]::NewLine
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $parent -Force
    }
    $tempPath = "$Path.tmp"
    [System.IO.File]::WriteAllText($tempPath, $json, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $tempPath -Destination $Path -Force
    Complete-Step -Context $Context -Name $StepName -Detail "encrypted backup of $(@($config.Accounts).Count) account(s) -> $Path"
    Write-LogInfo 'Keep the password separate from the backup. Do not commit the backup file.'
}

function Restore-AccountBackup {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$StepName)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw (New-ToolException -Message "Backup file not found: $Path" -Hint 'Usage: ab restore [path]')
    }
    try {
        $envelope = [System.IO.File]::ReadAllText($Path) | ConvertFrom-Json
    }
    catch {
        throw (New-ToolException -Message "The backup file is not readable JSON: $Path" -Hint 'Point ab restore at a file created by ab.')
    }
    if ([string](Get-OptionalProperty -InputObject $envelope -Name 'format') -ne $ACCOUNTS_BACKUP_FORMAT) {
        throw (New-ToolException -Message 'That file is not a gh-tool account backup.' -Hint 'Point ab restore at a file created by ab.')
    }
    if ([int](Get-OptionalProperty -InputObject $envelope -Name 'version') -ne 1) {
        throw (New-ToolException -Message 'That backup uses an unsupported format version.' -Hint 'Update gh-tool and try again.')
    }

    $accountsPath = Get-AccountsFilePath
    if ($Context.Options.DryRun) {
        Write-LogDryRun "decrypt $Path and restore accounts into $accountsPath"
        Complete-Step -Context $Context -Name $StepName -Detail "would restore $Path into $accountsPath"
        return
    }
    if (Test-Path -LiteralPath $accountsPath -PathType Leaf) {
        Confirm-DestructiveAction -Options $Context.Options -Description "Replace the accounts in $accountsPath with the backup from $Path?"
    }

    $password = Read-AccountBackupPassword -Prompt 'Backup password'
    $plainText = Unprotect-AccountBackupText -Envelope $envelope -Password $password
    try {
        $parsed = $plainText | ConvertFrom-Json
    }
    catch {
        throw (New-ToolException -Message 'The decrypted backup is not valid JSON.' -Hint 'The backup file may be damaged.')
    }
    if ($null -eq $parsed) {
        throw (New-ToolException -Message 'The backup is empty.' -Hint 'The backup file may be damaged.')
    }

    $entries = @(Get-OptionalProperty -InputObject $parsed -Name 'accounts' | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-AccountEntry -Entry $_ })
    $defaultId = [string](Get-OptionalProperty -InputObject $parsed -Name 'default')
    if ($defaultId -and -not (@($entries | Where-Object { $_.id -eq $defaultId }).Count -gt 0)) {
        Write-LogWarning "The backup's active account '$defaultId' is not in the backup; no account will be active."
        $defaultId = ''
    }
    $restored = [pscustomobject]@{
        Path     = $accountsPath
        Default  = $defaultId
        Accounts = [object[]]$entries
    }
    $null = Save-AccountsConfig -Config $restored
    Complete-Step -Context $Context -Name $StepName -Detail "restored $($entries.Count) account(s) -> $accountsPath"
}

function Invoke-QuickAccountBackup {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Account backup'
    Enter-Step -Report $Context.Report -Name $stepName
    $values = @($Context.Options.Values | Where-Object { $_ })
    $subcommand = 'create'
    $pathArgument = ''
    if ($values.Count -gt 0) {
        $first = ([string]$values[0]).ToLowerInvariant()
        if ($first -eq 'restore') {
            $subcommand = 'restore'
            if ($values.Count -gt 1) { $pathArgument = [string]$values[1] }
        }
        elseif ($first -in @('create', 'backup')) {
            $subcommand = 'create'
            if ($values.Count -gt 1) { $pathArgument = [string]$values[1] }
        }
        else {
            $subcommand = 'create'
            $pathArgument = [string]$values[0]
        }
    }

    $path = Resolve-AccountBackupPath -Path $pathArgument
    if ($subcommand -eq 'restore') {
        Restore-AccountBackup -Context $Context -Path $path -StepName $stepName
    }
    else {
        New-AccountBackup -Context $Context -Path $path -StepName $stepName
    }
}
