<#
.SYNOPSIS
    Bundles gh-tool.ps1 and its gh-tool\ modules into one self-contained script.

.DESCRIPTION
    The bundle behaves exactly like the modular tool but needs no gh-tool folder, so it can be
    copied or shared as a single file. Rebuild it after every change to a module.

.EXAMPLE
    .\build-single-file.ps1 -OutputPath .\dist\gh-tool.ps1
#>
[CmdletBinding()]
param(
    [string]$OutputPath = (Join-Path $PSScriptRoot 'gh-tool.bundle.ps1')
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$entryPath = Join-Path $PSScriptRoot 'gh-tool.ps1'
$moduleDirectory = Join-Path $PSScriptRoot 'gh-tool'
$loaderStartMarker = '# region module loader'
$loaderEndMarker = '# endregion module loader'

$entryText = [System.IO.File]::ReadAllText($entryPath)
$loaderPattern = '(?s)' + [regex]::Escape($loaderStartMarker) + '.*?' + [regex]::Escape($loaderEndMarker)
if ($entryText -notmatch $loaderPattern) {
    throw "Could not find the module loader region in $entryPath."
}

$moduleNames = [regex]::Matches($Matches[0], "'([^']+\.ps1)'") | ForEach-Object { $_.Groups[1].Value }
if (-not $moduleNames) { throw 'The module list in the loader region is empty.' }

$bundledModules = foreach ($moduleName in $moduleNames) {
    $modulePath = Join-Path $moduleDirectory $moduleName
    if (-not (Test-Path -LiteralPath $modulePath -PathType Leaf)) { throw "Missing module $modulePath." }
    "# ---- module: $moduleName ----`r`n" + [System.IO.File]::ReadAllText($modulePath)
}

$pathVariables = "`$script:ToolEntryPath = `$PSCommandPath`r`n`$script:ToolDirectoryPath = `$PSScriptRoot`r`n"
$replacement = $pathVariables + ($bundledModules -join "`r`n")
$bundleText = [regex]::Replace($entryText, $loaderPattern, { param($match) $replacement })

$outputDirectory = Split-Path -Parent $OutputPath
if ($outputDirectory -and -not (Test-Path -LiteralPath $outputDirectory)) { New-Item -ItemType Directory -Path $outputDirectory | Out-Null }
[System.IO.File]::WriteAllText($OutputPath, $bundleText, [System.Text.UTF8Encoding]::new($false))
Write-Host "Wrote $OutputPath ($($moduleNames.Count) modules)"
