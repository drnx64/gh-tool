# ----------------------------------------------------------------------------
# Logging
# ----------------------------------------------------------------------------
# Every PAT the tool resolves is registered here and masked before it reaches the console,
# so a stray debug line can never print a token.
$script:RedactSecrets = [System.Collections.Generic.List[string]]::new()

# The PAT handed to git for one run, and whether the session had one of its own before.
$script:GhTokenTouched = $false
$script:PreviousGhToken = $null
$script:GhStructuredOutput = $null
$script:GhStructuredWarnings = [System.Collections.Generic.List[string]]::new()
$script:GhStructuredDryRun = [System.Collections.Generic.List[string]]::new()

function Protect-SecretText {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return $Text }
    $protected = $Text
    foreach ($secret in @($script:RedactSecrets)) {
        if ($secret) { $protected = $protected.Replace($secret, '***') }
    }
    return $protected
}

function Write-LogMessage {
    param(
        [Parameter(Mandatory)][ValidateSet('INFO', 'SUCCESS', 'WARN', 'ERROR', 'DEBUG', 'DRYRUN')][string]$Level,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text
    )
    if ($Level -eq 'DEBUG' -and -not $script:IsVerboseLoggingEnabled) { return }
    if ($script:GhStructuredOutput) {
        if ($Level -eq 'WARN') { $script:GhStructuredWarnings.Add((Protect-SecretText -Text $Text)) }
        elseif ($Level -eq 'DRYRUN') { $script:GhStructuredDryRun.Add((Protect-SecretText -Text $Text)) }
        return
    }

    $tag = ('[{0}]' -f $Level).PadRight($LOG_TAG_WIDTH)
    Write-Host $tag -ForegroundColor $LOG_LEVEL_COLORS[$Level] -NoNewline
    Write-Host (Protect-SecretText -Text $Text)
}

function Write-LogInfo    { param([string]$Text) Write-LogMessage -Level 'INFO' -Text $Text }
function Write-LogSuccess { param([string]$Text) Write-LogMessage -Level 'SUCCESS' -Text $Text }
function Write-LogWarning { param([string]$Text) Write-LogMessage -Level 'WARN' -Text $Text }
function Write-LogError   { param([string]$Text) Write-LogMessage -Level 'ERROR' -Text $Text }
function Write-LogDebug   { param([string]$Text) Write-LogMessage -Level 'DEBUG' -Text $Text }
function Write-LogDryRun  { param([string]$Text) Write-LogMessage -Level 'DRYRUN' -Text $Text }

function Write-TreeLine {
    param(
        [Parameter(Mandatory)][string]$Text,
        [Parameter(Mandatory)][bool]$IsLast,
        [string]$Color = 'Gray'
    )
    if ($script:GhStructuredOutput) { return }
    $connector = if ($IsLast) { $GLYPH_LAST } else { $GLYPH_BRANCH }
    Write-Host ($TREE_INDENT + $connector + ' ') -ForegroundColor DarkGray -NoNewline
    Write-Host (Protect-SecretText -Text $Text) -ForegroundColor $Color
}

function Write-SectionTitle {
    param([Parameter(Mandatory)][string]$Title)
    if ($script:GhStructuredOutput) { return }
    $rule = $GLYPH_RULE * 3
    Write-Host "$rule $Title $rule" -ForegroundColor Cyan
}

function New-ToolException {
    param(
        [Parameter(Mandatory)][string]$Message,
        [string]$Hint = '',
        [string[]]$Details = @()
    )
    $exception = [System.InvalidOperationException]::new($Message)
    $exception.Data['Hint'] = $Hint
    $exception.Data['Details'] = [string[]]$Details
    return $exception
}

function Write-ToolFailure {
    param([Parameter(Mandatory)][System.Management.Automation.ErrorRecord]$ErrorRecord)

    $exception = $ErrorRecord.Exception
    $script:GhLastError = $exception.Message
    if ($exception.Data['Hint']) { $script:GhLastErrorHint = [string]$exception.Data['Hint'] }
    Write-LogError $exception.Message

    $rows = [System.Collections.Generic.List[string]]::new()
    $hint = $exception.Data['Hint']
    if ($hint) { $rows.Add("Hint: $hint") }
    foreach ($detail in @($exception.Data['Details'])) {
        if ($detail) { $rows.Add([string]$detail) }
    }
    for ($index = 0; $index -lt $rows.Count; $index++) {
        Write-TreeLine -Text $rows[$index] -IsLast ($index -eq $rows.Count - 1) -Color Yellow
    }
    Write-LogDebug $ErrorRecord.ScriptStackTrace
}
