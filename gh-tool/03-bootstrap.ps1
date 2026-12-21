# ----------------------------------------------------------------------------
# Bootstrap: argument translation, execution policy, elevation
# ----------------------------------------------------------------------------
function Test-IsWindowsPlatform {
    return [System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT
}

function Test-IsElevatedSession {
    if (-not (Test-IsWindowsPlatform)) { return $true }
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-CurrentShellPath {
    return (Get-Process -Id $PID).Path
}

function ConvertTo-SingleQuotedLiteral {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)
    $quoteCharacters = "(['\u2018\u2019\u201A\u201B])"
    $escaped = [regex]::Replace($Text, $quoteCharacters, '$1$1')
    return "'" + $escaped + "'"
}

function ConvertTo-RelaunchCommand {
    param(
        [Parameter(Mandatory)][string]$ScriptPath,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Parameters
    )
    $segments = [System.Collections.Generic.List[string]]::new()
    $segments.Add('& ' + (ConvertTo-SingleQuotedLiteral $ScriptPath))

    foreach ($name in $Parameters.Keys) {
        $value = $Parameters[$name]
        if ($value -is [System.Management.Automation.SwitchParameter]) {
            if ($value.IsPresent) { $segments.Add("-$name") }
            continue
        }
        $quotedValues = @($value) | ForEach-Object { ConvertTo-SingleQuotedLiteral ([string]$_) }
        $segments.Add("-$name")
        $segments.Add($quotedValues -join ',')
    }
    $segments.Add('-BootstrapCompleted')
    $segments.Add('; exit $LASTEXITCODE')
    return $segments -join ' '
}

function ConvertTo-EncodedCommand {
    param([Parameter(Mandatory)][string]$CommandText)
    return [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($CommandText))
}

function Select-ForwardableParameters {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters)
    $forwardable = @{}
    foreach ($name in $BoundParameters.Keys) {
        if ($name -in @('RemainingArguments', 'BootstrapCompleted')) { continue }
        $forwardable[$name] = $BoundParameters[$name]
    }
    return $forwardable
}

function Split-GnuOptionToken {
    param([Parameter(Mandatory)][string]$Token)
    $separatorIndex = $Token.IndexOf('=')
    if ($Token.StartsWith('--') -and $separatorIndex -gt 2) {
        return @{ Name = $Token.Substring(0, $separatorIndex); InlineValue = $Token.Substring($separatorIndex + 1) }
    }
    return @{ Name = $Token; InlineValue = $null }
}

function Convert-GnuArgumentsToParameters {
    param([Parameter(Mandatory)][string[]]$Tokens)

    $parameters = @{}
    $index = 0
    while ($index -lt $Tokens.Count) {
        $split = Split-GnuOptionToken -Token $Tokens[$index]
        $option = $GNU_OPTION_TABLE[$split.Name]
        if ($null -eq $option) {
            $validOptions = ($GNU_OPTION_TABLE.Keys | Sort-Object) -join ' '
            throw (New-ToolException -Message "Unrecognized argument '$($Tokens[$index])'." -Hint "Valid long options: $validOptions. A bare value here means the previous flag only took one value; use --paths for several paths.")
        }
        $index++

        if ($option.ValueKind -eq 'None') {
            $parameters[$option.Parameter] = if ($option.ContainsKey('Value')) { $option.Value } else { $true }
            continue
        }

        $values = [System.Collections.Generic.List[string]]::new()
        if ($null -ne $split.InlineValue) { $values.Add($split.InlineValue) }
        $canTakeMore = $option.ValueKind -eq 'List' -or $values.Count -eq 0
        while ($canTakeMore -and $index -lt $Tokens.Count -and -not $Tokens[$index].StartsWith('--')) {
            $values.Add($Tokens[$index])
            $index++
            $canTakeMore = $option.ValueKind -eq 'List'
        }
        if ($values.Count -eq 0) {
            throw (New-ToolException -Message "Option '$($split.Name)' requires a value.")
        }
        $parameters[$option.Parameter] = if ($option.ValueKind -eq 'List') { [string[]]$values } else { $values[0] }
    }
    return $parameters
}

function Invoke-GnuArgumentTranslation {
    param(
        [Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters,
        [Parameter(Mandatory)][string[]]$Tokens
    )
    if ([string]::IsNullOrEmpty($script:ToolEntryPath)) {
        throw (New-ToolException -Message 'GNU-style options need the script to run from a file.' -Hint 'Use PowerShell-style parameters such as -Message and -Pr.')
    }
    $forwarded = Select-ForwardableParameters -BoundParameters $BoundParameters
    $verbEntry = Find-ShortcutEntry -Token $Tokens[0]
    $translated = if ($verbEntry) {
        Convert-ShortcutToParameters -Entry $verbEntry -Tokens @($Tokens | Select-Object -Skip 1)
    }
    else {
        Convert-GnuArgumentsToParameters -Tokens $Tokens
    }
    foreach ($name in $translated.Keys) { $forwarded[$name] = $translated[$name] }
    Resolve-ForwardedConflicts -Parameters $forwarded

    & $script:ToolEntryPath @forwarded
    exit $LASTEXITCODE
}

function Test-ExecutionPolicyBlocksScripts {
    return (Get-ExecutionPolicy) -in @('Restricted', 'AllSigned')
}

function Unblock-ScriptFile {
    if (-not (Test-IsWindowsPlatform)) { return }
    $zoneStream = Get-Item -LiteralPath $script:ToolEntryPath -Stream 'Zone.Identifier' -ErrorAction SilentlyContinue
    if ($zoneStream) { Unblock-File -LiteralPath $script:ToolEntryPath }
}

function Restart-SelfWithBypassPolicy {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters)
    $parameters = Select-ForwardableParameters -BoundParameters $BoundParameters
    $commandText = ConvertTo-RelaunchCommand -ScriptPath $script:ToolEntryPath -Parameters $parameters

    Write-LogWarning 'Execution policy blocks scripts. Relaunching with a process-scoped Bypass policy.'
    & (Get-CurrentShellPath) -NoProfile -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand (ConvertTo-EncodedCommand $commandText)
    exit $LASTEXITCODE
}

function Test-GitDirectoryIsReadOnlyForCurrentUser {
    # git writes to stderr when the folder is not a repository, and under the script-wide
    # EAP=Stop that stderr record terminates the run before the banner prints. Stand the
    # preference down around this one probe, exactly as Invoke-GitCommand does.
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { $gitDirectory = & git rev-parse --absolute-git-dir 2>$null }
    finally { $ErrorActionPreference = $previousPreference }
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($gitDirectory)) { return $false }

    $probePath = Join-Path $gitDirectory ".$TOOL_NAME-write-probe-$PID"
    try {
        [System.IO.File]::WriteAllText($probePath, '')
        Remove-Item -LiteralPath $probePath -Force
        return $false
    }
    catch [System.UnauthorizedAccessException] {
        return $true
    }
    catch {
        Write-LogDebug "Write probe inconclusive: $($_.Exception.Message)"
        return $false
    }
}

function Test-ElevationRequired {
    if (-not (Test-IsWindowsPlatform)) { return $false }
    if (Test-IsElevatedSession) { return $false }
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return $false }
    return Test-GitDirectoryIsReadOnlyForCurrentUser
}

function Restart-SelfElevated {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters)
    $parameters = Select-ForwardableParameters -BoundParameters $BoundParameters
    $commandText = ConvertTo-RelaunchCommand -ScriptPath $script:ToolEntryPath -Parameters $parameters
    $shellArguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-OutputFormat', 'Text', '-EncodedCommand', (ConvertTo-EncodedCommand $commandText))

    Write-LogWarning 'The .git directory is not writable for this user. Relaunching elevated in a new window.'
    try {
        Start-Process -FilePath (Get-CurrentShellPath) -ArgumentList $shellArguments -Verb RunAs -WorkingDirectory (Get-Location).ProviderPath | Out-Null
    }
    catch {
        throw (New-ToolException -Message 'Elevation was cancelled or denied.' -Hint 'Fix the permissions on the .git directory or start the terminal as Administrator.' -Details @($_.Exception.Message))
    }
    exit 0
}

function Invoke-Bootstrap {
    param(
        [Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$UnrecognizedTokens,
        [Parameter(Mandatory)][bool]$IsBootstrapCompleted
    )
    if ($UnrecognizedTokens.Count -gt 0) {
        Invoke-GnuArgumentTranslation -BoundParameters $BoundParameters -Tokens $UnrecognizedTokens
    }
    if ($IsBootstrapCompleted -or [string]::IsNullOrEmpty($script:ToolEntryPath)) { return }

    if (Test-ExecutionPolicyBlocksScripts) { Restart-SelfWithBypassPolicy -BoundParameters $BoundParameters }
    Unblock-ScriptFile
    if (Test-ElevationRequired) { Restart-SelfElevated -BoundParameters $BoundParameters }
}
