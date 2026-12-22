# ----------------------------------------------------------------------------
# hk: install, remove, or inspect the git pre-commit secret-scan hook
# ----------------------------------------------------------------------------
# The hook runs `gh-tool.ps1 sc` before every commit, so secrets are blocked even
# when someone commits with plain git instead of gh-tool. It is written in POSIX sh
# because Git for Windows runs hooks through its bundled shell.
$SECRET_HOOK_MARKER = '# gh-tool-secret-scan-hook'
$SECRET_HOOK_BACKUP_SUFFIX = '.before-gh-tool'

function ConvertTo-ShSingleQuoted {
    param([Parameter(Mandatory)][string]$Text)
    return "'" + $Text.Replace("'", "'\''") + "'"
}

function Get-RepositoryHooksDirectory {
    param([Parameter(Mandatory)]$Context)
    $root = $Context.Repository.Root
    $result = Invoke-GitCommand -Arguments @('rev-parse', '--git-path', 'hooks') -WorkingDirectory $root
    $value = [string](@($result.Output) | Select-Object -First 1)
    if (-not $value) {
        throw (New-ToolException -Message 'The git hooks folder could not be located.' -Hint 'Run this inside a git repository.')
    }
    if (-not [System.IO.Path]::IsPathRooted($value)) { $value = Join-Path $root $value }
    return [System.IO.Path]::GetFullPath($value)
}

function Get-SecretHookState {
    param([Parameter(Mandatory)][string]$HookPath)
    if (-not (Test-Path -LiteralPath $HookPath -PathType Leaf)) { return 'missing' }
    $text = [System.IO.File]::ReadAllText($HookPath)
    if ($text.Contains($SECRET_HOOK_MARKER)) { return 'managed' }
    return 'foreign'
}

function New-SecretHookScript {
    $toolPath = ([string]$script:ToolEntryPath) -replace '\\', '/'
    $lines = @(
        '#!/bin/sh',
        $SECRET_HOOK_MARKER,
        '# Installed by gh-tool (hk). Runs the secret scan on staged changes.',
        '# Remove with: gh-tool.ps1 hk remove',
        ('TOOL=' + (ConvertTo-ShSingleQuoted -Text $toolPath)),
        'if [ ! -f "$TOOL" ]; then exit 0; fi',
        'if command -v pwsh >/dev/null 2>&1; then',
        '  POWERSHELL=pwsh',
        'elif command -v powershell >/dev/null 2>&1; then',
        '  POWERSHELL=powershell',
        'else',
        '  echo "gh-tool secret scan skipped: PowerShell was not found" >&2',
        '  exit 0',
        'fi',
        'SHELL_ARGS="-NoProfile -File"',
        'case "$(uname -s 2>/dev/null)" in MINGW*|MSYS*|CYGWIN*) SHELL_ARGS="-NoProfile -ExecutionPolicy Bypass -File" ;; esac',
        'OUTPUT=$(GH_TOOL_NO_UPDATE_CHECK=1 GH_TOOL_NO_LAUNCHER_PROMPT=1 "$POWERSHELL" $SHELL_ARGS "$TOOL" sc 2>&1)',
        'STATUS=$?',
        'if [ "$STATUS" -ne 0 ]; then',
        '  printf "%s\n" "$OUTPUT" >&2',
        '  echo "Commit blocked by the gh-tool secret scan. Remove the secret, or bypass once with: git commit --no-verify" >&2',
        'fi',
        'exit "$STATUS"'
    )
    return (($lines -join "`n") + "`n")
}

function Invoke-QuickHooks {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Secret-scan hook'
    Enter-Step -Report $Context.Report -Name $stepName
    $values = @($Context.Options.Values | Where-Object { $_ })
    $subcommand = if ($values.Count -gt 0) { ([string]$values[0]).ToLowerInvariant() } else { 'status' }
    $hooksDirectory = Get-RepositoryHooksDirectory -Context $Context
    $hookPath = Join-Path $hooksDirectory 'pre-commit'
    $backupPath = $hookPath + $SECRET_HOOK_BACKUP_SUFFIX
    $state = Get-SecretHookState -HookPath $hookPath

    switch ($subcommand) {
        { $_ -in @('status', 'show', 'list') } {
            $stateText = switch ($state) {
                'managed' { 'installed (runs the secret scan before every commit)' }
                'foreign' { 'not installed by gh-tool (another pre-commit hook exists)' }
                default { 'not installed' }
            }
            Write-Host ''
            Write-Host '  Secret-scan pre-commit hook' -ForegroundColor Cyan
            Write-Host ("  Path    {0}" -f $hookPath)
            Write-Host ("  State   {0}" -f $stateText)
            Write-Host ''
            Write-Host '  Install with: hk install     Remove with: hk remove' -ForegroundColor DarkGray
            $Context.Report.Quiet = $true
        }
        'install' {
            if ($Context.Options.DryRun) {
                Write-LogDryRun "write $hookPath"
                if ($state -eq 'foreign') { Write-LogDryRun "back up the existing hook to $backupPath" }
                Complete-Step -Context $Context -Name $stepName -Detail 'would install the pre-commit secret-scan hook'
                return
            }
            if (-not (Test-Path -LiteralPath $hooksDirectory -PathType Container)) {
                $null = New-Item -ItemType Directory -Path $hooksDirectory -Force
            }
            if ($state -eq 'foreign') {
                if (-not $Context.Options.Yes) {
                    throw (New-ToolException -Message "A pre-commit hook already exists at $hookPath and was not installed by gh-tool." -Hint 'Run hk install --yes to back it up and replace it, or merge it by hand.')
                }
                Copy-Item -LiteralPath $hookPath -Destination $backupPath -Force
                Write-LogWarning "Existing pre-commit hook backed up to $backupPath"
            }
            $content = New-SecretHookScript
            [System.IO.File]::WriteAllText($hookPath, $content, [System.Text.UTF8Encoding]::new($false))
            if (Get-Command chmod -ErrorAction SilentlyContinue) {
                try { & chmod +x $hookPath 2>$null } catch { }
            }
            Complete-Step -Context $Context -Name $stepName -Detail "installed $hookPath"
            Write-LogInfo 'Commits now run the secret scan even outside gh-tool. Bypass once with: git commit --no-verify'
        }
        'remove' {
            if ($state -eq 'missing') {
                Complete-Step -Context $Context -Name $stepName -Detail 'no hook installed'
                return
            }
            if ($state -eq 'foreign') {
                throw (New-ToolException -Message "The pre-commit hook at $hookPath was not installed by gh-tool, so it was not removed." -Hint 'Delete or edit it by hand.')
            }
            if ($Context.Options.DryRun) {
                Write-LogDryRun "remove $hookPath"
                if (Test-Path -LiteralPath $backupPath -PathType Leaf) { Write-LogDryRun "restore $backupPath" }
                Complete-Step -Context $Context -Name $stepName -Detail 'would remove the pre-commit secret-scan hook'
                return
            }
            Remove-Item -LiteralPath $hookPath -Force
            if (Test-Path -LiteralPath $backupPath -PathType Leaf) {
                Move-Item -LiteralPath $backupPath -Destination $hookPath -Force
                Write-LogInfo "Restored the earlier pre-commit hook from $backupPath"
            }
            Complete-Step -Context $Context -Name $stepName -Detail "removed $hookPath"
        }
        default {
            throw (New-ToolException -Message "Unknown hooks command '$subcommand'." -Hint 'Usage: hk [status|install|remove]')
        }
    }
}
