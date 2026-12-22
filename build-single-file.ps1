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
    [string]$OutputPath = ''
)

if (-not $OutputPath) {
    $OutputPath = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'gh-tool.bundle.ps1'
}

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$entryPath = Join-Path $scriptRoot 'gh-tool.ps1'
$moduleDirectory = Join-Path $scriptRoot 'gh-tool'
$loaderStartMarker = '# region module loader'
$loaderEndMarker = '# endregion module loader'

$entryText = [System.IO.File]::ReadAllText($entryPath)
$loaderPattern = '(?s)' + [regex]::Escape($loaderStartMarker) + '.*?' + [regex]::Escape($loaderEndMarker)
$moduleFiles = @(Get-ChildItem -LiteralPath $moduleDirectory -Filter '*.ps1' -File | Sort-Object Name)
if ($moduleFiles.Count -eq 0) { throw 'The gh-tool folder has no module files.' }

if ($entryText -match $loaderPattern) {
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
}
else {
    # Already a bundled script: keep its header and entry point, and rebuild the module
    # section from every .ps1 file in the gh-tool folder.
    $markers = [regex]::Matches($entryText, '(?m)^# ---- module: (?<name>[^\r\n]+?\.ps1) ----\r?$')
    if ($markers.Count -eq 0) { throw "Could not find a module loader region or bundled module markers in $entryPath." }

    $header = $entryText.Substring(0, $markers[0].Index)
    $tailStart = $entryText.LastIndexOf("`r`n`$script:IsVerboseLoggingEnabled")
    if ($tailStart -lt 0) { $tailStart = $entryText.LastIndexOf("`n`$script:IsVerboseLoggingEnabled") }
    if ($tailStart -lt 0) { throw "Could not locate the entry point after the bundled modules in $entryPath." }
    $tail = $entryText.Substring($tailStart)

    $moduleNames = @($moduleFiles | ForEach-Object { $_.Name })
    $bundledModules = foreach ($moduleFile in $moduleFiles) {
        "# ---- module: $($moduleFile.Name) ----`r`n" + [System.IO.File]::ReadAllText($moduleFile.FullName)
    }
    $bundleText = $header + ($bundledModules -join "`r`n") + $tail
}

$outputDirectory = Split-Path -Parent $OutputPath
if ($outputDirectory -and -not (Test-Path -LiteralPath $outputDirectory)) { New-Item -ItemType Directory -Path $outputDirectory | Out-Null }
[System.IO.File]::WriteAllText($OutputPath, $bundleText, [System.Text.UTF8Encoding]::new($false))
Write-Host "Wrote $OutputPath ($($moduleNames.Count) modules)"
