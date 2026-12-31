#Requires -Version 5.1
<#
.SYNOPSIS
    Builds the gh-tool release archive and renders install manifests with a real SHA256.

.DESCRIPTION
    Creates dist\gh-tool-<version>.zip containing a bundled gh-tool.ps1, writes a matching
    .sha256 checksum file, and renders the Scoop and Winget manifests into dist\packaging
    with the release URL and checksum filled in. Nothing in the repository is modified.

.EXAMPLE
    pwsh -NoProfile -File packaging\build-release.ps1 -Tag v3.0.0
#>
[CmdletBinding()]
param(
    [string]$Tag = '',
    [string]$Version = '',
    [string]$OutputDirectory = ''
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$packagingDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$repositoryRoot = Split-Path -Parent $packagingDirectory
$owner = 'drnx64'
$repositoryName = 'gh-tool'

$constantsPath = Join-Path (Join-Path $repositoryRoot 'gh-tool') '01-constants.ps1'
$constantsText = [System.IO.File]::ReadAllText($constantsPath)
if ($Tag) {
    $Version = $Tag.Trim().TrimStart('v', 'V')
}
elseif (-not $Version) {
    $versionMatch = [regex]::Match($constantsText, "(?m)^\`$TOOL_VERSION\s*=\s*'([^']+)'")
    if (-not $versionMatch.Success) { throw 'Could not read TOOL_VERSION from gh-tool\01-constants.ps1.' }
    $Version = $versionMatch.Groups[1].Value
}
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    throw "Release version '$Version' must look like 1.2.3 (no leading v)."
}
$constantMatch = [regex]::Match($constantsText, "(?m)^\`$TOOL_VERSION\s*=\s*'([^']+)'")
if ($constantMatch.Success -and $constantMatch.Groups[1].Value -ne $Version) {
    throw "TOOL_VERSION is '$($constantMatch.Groups[1].Value)' but the release version is '$Version'. Bump TOOL_VERSION first."
}

if (-not $OutputDirectory) { $OutputDirectory = Join-Path $repositoryRoot 'dist' }
elseif (-not [System.IO.Path]::IsPathRooted($OutputDirectory)) { $OutputDirectory = Join-Path $repositoryRoot $OutputDirectory }
if (-not (Test-Path -LiteralPath $OutputDirectory)) { New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null }

$packageName = "gh-tool-$Version"
$zipPath = Join-Path $OutputDirectory "$packageName.zip"
$hashPath = "$zipPath.sha256"
$stageRoot = Join-Path $OutputDirectory ".stage-$Version"
$packageDirectory = Join-Path $stageRoot $packageName
if (Test-Path -LiteralPath $stageRoot) { Remove-Item -LiteralPath $stageRoot -Recurse -Force }
New-Item -ItemType Directory -Path $packageDirectory -Force | Out-Null

$buildScript = Join-Path $repositoryRoot 'build-single-file.ps1'
& $buildScript -OutputPath (Join-Path $packageDirectory 'gh-tool.ps1')
foreach ($fileName in @('README.md', 'SKILL.md', 'LICENSE', 'gh-accounts.template.json', 'setup.ps1')) {
    $source = Join-Path $repositoryRoot $fileName
    if (Test-Path -LiteralPath $source -PathType Leaf) { Copy-Item -LiteralPath $source -Destination $packageDirectory }
}
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
Compress-Archive -Path $packageDirectory -DestinationPath $zipPath -CompressionLevel Optimal
$sha256 = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
$checksumLine = "$sha256  $packageName.zip`n"
[System.IO.File]::WriteAllText($hashPath, $checksumLine, (New-Object System.Text.UTF8Encoding($false)))

$releaseUrl = "https://github.com/$owner/$repositoryName/releases/download/v$Version/$packageName.zip"

$manifestRoot = Join-Path $OutputDirectory 'packaging'
$scoopDirectory = Join-Path $manifestRoot 'scoop'
$wingetDirectory = Join-Path $manifestRoot 'winget'
New-Item -ItemType Directory -Path $scoopDirectory, $wingetDirectory -Force | Out-Null

$scoopTemplatePath = Join-Path (Join-Path $packagingDirectory 'scoop') 'gh-tool.json'
$scoop = [System.IO.File]::ReadAllText($scoopTemplatePath) | ConvertFrom-Json
$scoop.version = $Version
$scoop.url = $releaseUrl
$scoop | Add-Member -NotePropertyName 'hash' -NotePropertyValue $sha256 -Force
$scoop.extract_dir = $packageName
$scoop.autoupdate.url = "https://github.com/$owner/$repositoryName/releases/download/v`$version/gh-tool-`$version.zip"
$scoop.autoupdate.extract_dir = 'gh-tool-$version'
$scoop.autoupdate | Add-Member -NotePropertyName 'hash' -NotePropertyValue ([pscustomobject]@{ url = "https://github.com/$owner/$repositoryName/releases/download/v`$version/gh-tool-`$version.zip.sha256" }) -Force
$scoopJson = ($scoop | ConvertTo-Json -Depth 8) + "`n"
$scoopOut = Join-Path $scoopDirectory 'gh-tool.json'
[System.IO.File]::WriteAllText($scoopOut, $scoopJson, (New-Object System.Text.UTF8Encoding($false)))

$wingetTemplatePath = Join-Path (Join-Path $packagingDirectory 'winget') 'drnx64.gh-tool.yaml'
$wingetText = [System.IO.File]::ReadAllText($wingetTemplatePath)
$wingetText = [regex]::Replace($wingetText, '(?m)^PackageVersion:.*$', "PackageVersion: $Version")
$wingetText = [regex]::Replace($wingetText, '(?m)^(\s*RelativeFilePath:).*$', "`$1 $packageName\gh-tool.ps1")
$wingetText = [regex]::Replace($wingetText, '(?m)^(\s*InstallerUrl:).*$', "`$1 $releaseUrl")
$wingetText = [regex]::Replace($wingetText, '(?m)^(\s*InstallerSha256:).*$', "`$1 $sha256")
$wingetOut = Join-Path $wingetDirectory 'drnx64.gh-tool.yaml'
[System.IO.File]::WriteAllText($wingetOut, $wingetText, (New-Object System.Text.UTF8Encoding($false)))
if ($wingetText -match '0{64}') { throw 'Rendered Winget manifest still has a placeholder SHA256.' }

$moduleDirectory = Join-Path (Join-Path $manifestRoot 'psgallery') 'gh-tool'
New-Item -ItemType Directory -Path $moduleDirectory -Force | Out-Null
$manifestText = [System.IO.File]::ReadAllText((Join-Path $repositoryRoot 'gh-tool.psd1'))
$manifestText = [regex]::Replace($manifestText, "(?m)^(\s*ModuleVersion\s*=\s*)'[^']+'", "`$1'$Version'")
[System.IO.File]::WriteAllText((Join-Path $moduleDirectory 'gh-tool.psd1'), $manifestText, (New-Object System.Text.UTF8Encoding($false)))
Copy-Item -LiteralPath (Join-Path $repositoryRoot 'gh-tool.psm1') -Destination $moduleDirectory
Copy-Item -LiteralPath (Join-Path $packageDirectory 'gh-tool.ps1') -Destination $moduleDirectory
foreach ($fileName in @('README.md', 'SKILL.md', 'LICENSE')) {
    $source = Join-Path $repositoryRoot $fileName
    if (Test-Path -LiteralPath $source -PathType Leaf) { Copy-Item -LiteralPath $source -Destination $moduleDirectory }
}

Remove-Item -LiteralPath $stageRoot -Recurse -Force

Write-Host "Built $zipPath"
Write-Host "SHA256 $sha256"
Write-Host "Wrote $hashPath"
Write-Host "Wrote $scoopOut"
Write-Host "Wrote $wingetOut"
Write-Host "Wrote $moduleDirectory"
