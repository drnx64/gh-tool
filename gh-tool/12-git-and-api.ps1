# ----------------------------------------------------------------------------
# Git execution
# ----------------------------------------------------------------------------
function Invoke-GitCommand {
    param(
        [Parameter(Mandatory)][string[]]$Arguments,
        [string]$WorkingDirectory
    )
    $fullArguments = @(if ($WorkingDirectory) { @('-C', $WorkingDirectory) + $Arguments } else { $Arguments })
    Write-LogDebug ('git ' + ($fullArguments -join ' '))

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        # A blank stderr line stringifies to its exception type name on some PowerShell versions, so read the message itself.
        $lines = & git @fullArguments 2>&1 | ForEach-Object { if ($_ -is [System.Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" } }
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    $output = @($lines | Where-Object { $_ -ne '' })
    Write-LogDebug "git exited with code $exitCode"
    return [pscustomobject]@{ ExitCode = $exitCode; Output = $output }
}

function Get-GitOutputOrNull {
    param(
        [Parameter(Mandatory)][string[]]$Arguments,
        [string]$WorkingDirectory
    )
    $result = Invoke-GitCommand -Arguments $Arguments -WorkingDirectory $WorkingDirectory
    if ($result.ExitCode -ne 0 -or $result.Output.Count -eq 0) { return $null }
    return $result.Output[0]
}

function Test-GitRefExists {
    param(
        [Parameter(Mandatory)][string]$Ref,
        [Parameter(Mandatory)][string]$Root
    )
    $result = Invoke-GitCommand -Arguments @('show-ref', '--verify', '--quiet', $Ref) -WorkingDirectory $Root
    return $result.ExitCode -eq 0
}

function Get-GitFailureDiagnosis {
    param([string[]]$Output = @())
    $combinedOutput = $Output -join "`n"
    foreach ($candidate in $GIT_FAILURE_PATTERNS) {
        if ($combinedOutput -match $candidate.Pattern) { return $candidate }
    }
    $lastLine = if ($Output.Count -gt 0) { $Output[-1] } else { 'git produced no output' }
    return @{ Summary = $lastLine; Hint = 'Run again with -VerboseLog to see the full git output.' }
}

function Confirm-GitSucceeded {
    param(
        [Parameter(Mandatory)]$Result,
        [Parameter(Mandatory)][string]$Operation
    )
    if ($Result.ExitCode -eq 0) { return }

    $diagnosis = Get-GitFailureDiagnosis -Output $Result.Output
    $details = @($Result.Output | Select-Object -Last $MAX_ERROR_DETAIL_LINES)
    throw (New-ToolException -Message "$Operation failed: $($diagnosis.Summary)" -Hint $diagnosis.Hint -Details $details)
}

function Invoke-GitMutation {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string[]]$Arguments,
        [Parameter(Mandatory)][string]$Operation
    )
    if ($Context.Options.DryRun) {
        Write-LogDryRun ('git ' + ($Arguments -join ' '))
        return $null
    }
    $result = Invoke-GitCommand -Arguments $Arguments -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation $Operation
    return $result
}

# ----------------------------------------------------------------------------
# GitHub API
# ----------------------------------------------------------------------------
function Invoke-GitHubMutation {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][ValidateSet('Post', 'Patch', 'Put', 'Delete')][string]$Method,
        [Parameter(Mandatory)][string]$Endpoint,
        [object]$Body = $null,
        [Parameter(Mandatory)][string]$Operation
    )
    $hasBody = $null -ne $Body -and -not ($Body -is [hashtable] -and $Body.Count -eq 0) -and -not ($Body -is [string] -and [string]::IsNullOrWhiteSpace($Body))
    if ($Context.Options.DryRun) {
        $bodyText = ''
        if ($hasBody) {
            if ($Body -is [string]) { $bodyText = $Body } else { $bodyText = ($Body | ConvertTo-Json -Depth 10 -Compress) }
        }
        $dryLine = ('{0} {1}/{2} {3}' -f $Method.ToUpper(), $GITHUB_API_BASE_URL, $Endpoint.TrimStart('/'), $bodyText).TrimEnd()
        Write-LogDryRun $dryLine
        return $null
    }
    if (-not $hasBody) { return Invoke-GitHubApi -Method $Method -Endpoint $Endpoint -Token $Context.Token.Value -Operation $Operation }
    return Invoke-GitHubApi -Method $Method -Endpoint $Endpoint -Body $Body -Token $Context.Token.Value -Operation $Operation
}

$script:GhCacheTtl = 0
$script:GhLastError = $null
$script:GhLastErrorHint = $null
$script:GhRateLimitWarned = $false

function Get-GitHubCachePath {
    return (Join-Path $script:ToolDirectoryPath 'gh-tool.cache.json')
}

function Get-GitHubCacheKey {
    param([Parameter(Mandatory)][string]$Endpoint, [Parameter(Mandatory)][string]$Token)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Token)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $hash = [System.BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').Substring(0, 16) }
    finally { $sha.Dispose() }
    return "$hash|$Endpoint"
}

function Read-GitHubCache {
    param([Parameter(Mandatory)][string]$Key)
    if ($script:GhCacheTtl -le 0) { return $null }
    try {
        $path = Get-GitHubCachePath
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
        $all = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
        $entry = Get-OptionalProperty -InputObject $all -Name 'entries'
        if ($null -eq $entry) { return $null }
        $value = Get-OptionalProperty -InputObject $entry -Name $Key
        if ($null -eq $value) { return $null }
        $expires = [double](Get-OptionalProperty -InputObject $value -Name 'expires')
        if ($expires -le [double][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()) { return $null }
        return [string](Get-OptionalProperty -InputObject $value -Name 'content')
    }
    catch { return $null }
}

function Save-GitHubCache {
    param([Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][AllowEmptyString()][string]$Content)
    if ($script:GhCacheTtl -le 0) { return }
    try {
        $path = Get-GitHubCachePath
        $entries = @{}
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            try {
                $existing = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
                $existingEntries = Get-OptionalProperty -InputObject $existing -Name 'entries'
                if ($existingEntries) {
                    foreach ($property in $existingEntries.PSObject.Properties) { $entries[$property.Name] = $property.Value }
                }
            }
            catch { }
        }
        $now = [double][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        $keep = @{}
        foreach ($name in $entries.Keys) {
            $entry = $entries[$name]
            $expires = [double](Get-OptionalProperty -InputObject $entry -Name 'expires')
            if ($expires -gt $now -and $name -ne $Key) { $keep[$name] = $entry }
            if ($keep.Count -ge 100) { break }
        }
        $keep[$Key] = @{ expires = ($now + [double]$script:GhCacheTtl); content = $Content }
        $json = (@{ version = 1; entries = $keep } | ConvertTo-Json -Depth 5)
        [System.IO.File]::WriteAllText($path, $json, [System.Text.UTF8Encoding]::new($false))
    }
    catch { }
}

$script:GitHubRateLimit = $null

function Get-ResponseHeaderValues {
    param(
        [AllowNull()]$Response,
        [Parameter(Mandatory)][string]$Name
    )
    if ($null -eq $Response) { return @() }
    try {
        $headers = $Response.Headers
        if ($null -eq $headers) { return @() }
        $value = $headers[$Name]
    }
    catch { return @() }
    if ($null -eq $value) { return @() }
    if ($value -is [string]) { return @($value) }
    if ($value -is [System.Collections.IEnumerable]) { return @($value | ForEach-Object { [string]$_ }) }
    return @([string]$value)
}

function Update-GitHubRateLimit {
    param([AllowNull()]$Response)
    if ($null -eq $Response) { return }
    $remainingValues = @(Get-ResponseHeaderValues -Response $Response -Name 'x-ratelimit-remaining')
    $limitValues = @(Get-ResponseHeaderValues -Response $Response -Name 'x-ratelimit-limit')
    if ($remainingValues.Count -eq 0 -or $limitValues.Count -eq 0) { return }
    $remaining = 0
    $limit = 0
    if (-not [int]::TryParse([string]$remainingValues[0], [ref]$remaining)) { return }
    if (-not [int]::TryParse([string]$limitValues[0], [ref]$limit)) { return }
    $resetValues = @(Get-ResponseHeaderValues -Response $Response -Name 'x-ratelimit-reset')
    $script:GitHubRateLimit = [pscustomobject]@{
        Remaining = $remaining
        Limit     = $limit
        Reset     = [string]($resetValues | Select-Object -First 1)
    }
    if ($limit -gt 0 -and ($remaining / [double]$limit) -lt 0.10 -and -not $script:GhRateLimitWarned) {
        $script:GhRateLimitWarned = $true
        Write-LogWarning "GitHub API rate limit is low: $remaining/$limit remaining."
    }
}

function Get-GitHubRateLimitText {
    if ($null -eq $script:GitHubRateLimit) { return '' }
    return ('[{0}/{1}]' -f $script:GitHubRateLimit.Remaining, $script:GitHubRateLimit.Limit)
}

function Write-GitHubRateLimitSummary {
    param([switch]$Compact)
    $text = Get-GitHubRateLimitText
    if (-not $text) { return }
    if ($Compact) { Write-Host $text -ForegroundColor DarkGray }
    else { Write-Host ('Rate       {0}' -f $text) -ForegroundColor DarkGray }
}

function Invoke-GitHubApi {
    param(
        [Parameter(Mandatory)][ValidateSet('Get', 'Post', 'Patch', 'Put', 'Delete')][string]$Method,
        [Parameter(Mandatory)][string]$Endpoint,
        [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][string]$Operation,
        [object]$Body = $null
    )
    $cleanEndpoint = $Endpoint.TrimStart('/')
    $cacheKey = $null
    if ($Method -eq 'Get' -and $script:GhCacheTtl -gt 0) {
        $cacheKey = Get-GitHubCacheKey -Endpoint $cleanEndpoint -Token $Token
        $cached = Read-GitHubCache -Key $cacheKey
        if ($null -ne $cached -and $cached -ne '') {
            Write-LogDebug "cache hit GET $cleanEndpoint"
            return ($cached | ConvertFrom-Json)
        }
    }
    $request = @{
        Method          = $Method
        Uri             = "$GITHUB_API_BASE_URL/$cleanEndpoint"
        TimeoutSec      = $GITHUB_API_TIMEOUT_SECONDS
        ErrorAction     = 'Stop'
        UseBasicParsing = $true
        Headers         = @{
            Authorization          = "Bearer $Token"
            Accept                 = 'application/vnd.github+json'
            'User-Agent'           = $USER_AGENT
            'X-GitHub-Api-Version' = $GITHUB_API_VERSION
        }
    }
    $hasBody = $null -ne $Body -and -not ($Body -is [hashtable] -and $Body.Count -eq 0) -and -not ($Body -is [string] -and [string]::IsNullOrWhiteSpace($Body))
    if ($hasBody) {
        $bodyText = if ($Body -is [string]) { $Body } else { $Body | ConvertTo-Json -Depth 10 -Compress }
        $request.Body = [System.Text.Encoding]::UTF8.GetBytes($bodyText)
        $request.ContentType = 'application/json; charset=utf-8'
    }

    Write-LogDebug "$($Method.ToUpper()) $($request.Uri)"
    # Reads are safe to repeat, so a dropped connection, rate limit, or 5xx gets a short backoff.
    $maxAttempts = if ($Method -eq 'Get') { $GITHUB_API_MAX_ATTEMPTS } else { 1 }
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        try {
            $response = Invoke-WebRequest @request
            Update-GitHubRateLimit -Response $response
            $content = [string]$response.Content
            if ([string]::IsNullOrWhiteSpace($content)) { return $null }
            if ($cacheKey) { Save-GitHubCache -Key $cacheKey -Content $content }
            return ($content | ConvertFrom-Json)
        }
        catch {
            $errorResponse = Get-OptionalProperty -InputObject $_.Exception -Name 'Response'
            if ($errorResponse) { Update-GitHubRateLimit -Response $errorResponse }
            $statusCode = Get-HttpStatusCode -Exception $_.Exception
            $isTransient = $statusCode -in @(0, 429, 500, 502, 503, 504)
            if (-not $isTransient -or $attempt -eq $maxAttempts) {
                throw (ConvertTo-GitHubApiException -ErrorRecord $_ -Operation $Operation)
            }
            $delaySeconds = $GITHUB_API_RETRY_BASE_SECONDS * [math]::Pow(2, $attempt - 1)
            Write-LogDebug "$Operation hit status $statusCode; retrying in ${delaySeconds}s ($attempt/$maxAttempts)"
            Start-Sleep -Seconds $delaySeconds
        }
    }
}

function Get-OptionalProperty {
    param(
        [Parameter(Mandatory)][AllowNull()]$InputObject,
        [Parameter(Mandatory)][string]$Name
    )
    if ($null -eq $InputObject) { return $null }
    $property = $InputObject.PSObject.Properties[$Name]
    if ($property) { return $property.Value }
    return $null
}

function Get-HttpStatusCode {
    param([Parameter(Mandatory)][System.Exception]$Exception)
    $response = Get-OptionalProperty -InputObject $Exception -Name 'Response'
    if ($null -eq $response) { return 0 }
    return [int]$response.StatusCode
}

function Get-ApiErrorMessage {
    param([Parameter(Mandatory)][System.Management.Automation.ErrorRecord]$ErrorRecord)
    $rawBody = if ($ErrorRecord.ErrorDetails) { $ErrorRecord.ErrorDetails.Message } else { $null }
    if (-not $rawBody) { return $ErrorRecord.Exception.Message }

    try { $parsed = $rawBody | ConvertFrom-Json }
    catch { return $rawBody }

    $messages = [System.Collections.Generic.List[string]]::new()
    $topLevelMessage = Get-OptionalProperty -InputObject $parsed -Name 'message'
    if ($topLevelMessage) { $messages.Add([string]$topLevelMessage) }
    $apiErrors = @(Get-OptionalProperty -InputObject $parsed -Name 'errors') | Where-Object { $null -ne $_ }
    foreach ($apiError in $apiErrors) {
        if ($apiError -is [string]) { $messages.Add($apiError); continue }
        $errorMessage = Get-OptionalProperty -InputObject $apiError -Name 'message'
        $errorCode = Get-OptionalProperty -InputObject $apiError -Name 'code'
        $errorField = Get-OptionalProperty -InputObject $apiError -Name 'field'
        if ($errorMessage) { $messages.Add([string]$errorMessage) }
        elseif ($errorCode) { $messages.Add("$errorField $errorCode".Trim()) }
    }
    if ($messages.Count -eq 0) { return $rawBody }
    return $messages -join '; '
}

function ConvertTo-GitHubApiException {
    param(
        [Parameter(Mandatory)][System.Management.Automation.ErrorRecord]$ErrorRecord,
        [Parameter(Mandatory)][string]$Operation
    )
    $statusCode = Get-HttpStatusCode -Exception $ErrorRecord.Exception
    $apiMessage = Get-ApiErrorMessage -ErrorRecord $ErrorRecord

    switch ($statusCode) {
        0 {
            $summary = 'Network failure or timeout reaching api.github.com'
            $hint = 'Check the network connection, proxy, and VPN, then retry.'
        }
        401 {
            $summary = "GitHub rejected the token (401): $apiMessage"
            $hint = "The token is invalid, expired, or revoked. Create a new one at https://github.com/settings/tokens and update $TOKEN_VARIABLE_NAME."
        }
        403 {
            $summary = "Forbidden (403): $apiMessage"
            $hint = 'The token lacks permission (classic: repo scope; fine-grained: Contents, Pull requests, Issues write), needs SSO authorization, or the rate limit was reached.'
        }
        404 {
            $summary = "Not found (404): $apiMessage"
            $hint = 'The repository does not exist, or the token cannot see it. Private repositories need a token with access.'
        }
        422 {
            $summary = "Validation failed (422): $apiMessage"
            $hint = 'Check that the branch is pushed and has commits ahead of the base branch, and that the item does not already exist.'
        }
        429 {
            $summary = "Rate limited (429): $apiMessage"
            $hint = 'Wait a few minutes before retrying.'
        }
        default {
            $summary = "HTTP $statusCode`: $apiMessage"
            $hint = 'Retry later. If the problem persists, check https://www.githubstatus.com.'
        }
    }
    return New-ToolException -Message "$Operation failed: $summary" -Hint $hint
}
