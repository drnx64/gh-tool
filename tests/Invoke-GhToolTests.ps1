<#
.SYNOPSIS
    Offline tests for gh-tool. Uses throwaway git repositories only; nothing touches GitHub.

.DESCRIPTION
    Run from anywhere:  pwsh ./tests/Invoke-GhToolTests.ps1
    The tool is copied to a temporary folder first, so its state files (settings, undo history) never land
    next to your real copy. Each test runs it in a child PowerShell inside a temporary repository whose
    "github.com" remote is redirected to a local bare repository.
    Exit code is the number of failed tests.
#>
[CmdletBinding()]
param([string]$ToolPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'gh-tool.ps1'))

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$shellPath = (Get-Process -Id $PID).Path
$workspace = Join-Path ([System.IO.Path]::GetTempPath()) ("gh-tool-tests-" + [guid]::NewGuid().ToString('N'))
$bareRepository = Join-Path $workspace 'remote.git'
$workRepository = Join-Path $workspace 'work'
$passed = 0
$failed = 0
$toolCopyDirectory = Join-Path $workspace 'tool'

function Invoke-Git {
    param([Parameter(Mandatory)][string[]]$Arguments)
    $output = & git -C $workRepository @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) { throw "git $($Arguments -join ' ') failed: $output" }
    return $output
}

function Invoke-Tool {
    param([Parameter(Mandatory)][string[]]$Arguments)
    Push-Location $workRepository
    try {
        $env:GITHUB_TOKEN = 'fake-token-for-offline-tests'
        $env:GH_TOKEN = ''
        $env:GH_TOOL_API_URL = 'http://127.0.0.1:9'
        $text = & $shellPath -NoProfile -File $ToolPath @Arguments 2>&1 | Out-String
        return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Text = $text }
    }
    finally { Pop-Location }
}

function Test-Case {
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][scriptblock]$Body)
    try {
        & $Body
        $script:passed++
        Write-Host "  PASS  $Name" -ForegroundColor Green
    }
    catch {
        $script:failed++
        Write-Host "  FAIL  $Name - $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}

function Assert-Succeeds {
    param($Result)
    Assert-True ($Result.ExitCode -eq 0) "exit code $($Result.ExitCode): $($Result.Text.Trim().Split("`n")[-3..-1] -join ' | ')"
}

New-Item -ItemType Directory -Path $workspace, $workRepository | Out-Null
New-Item -ItemType Directory -Path $toolCopyDirectory | Out-Null
Copy-Item -LiteralPath $ToolPath -Destination $toolCopyDirectory
$modulesDirectory = Join-Path (Split-Path -Parent $ToolPath) 'gh-tool'
if (Test-Path -LiteralPath $modulesDirectory -PathType Container) { Copy-Item -LiteralPath $modulesDirectory -Destination $toolCopyDirectory -Recurse }
$ToolPath = Join-Path $toolCopyDirectory (Split-Path -Leaf $ToolPath)
& git init -q --bare -b main $bareRepository
& git -C $workRepository init -q -b main
Invoke-Git @('config', 'user.email', 'tests@example.com') | Out-Null
Invoke-Git @('config', 'user.name', 'Tests') | Out-Null
Invoke-Git @('config', "url.$bareRepository.insteadOf", 'https://github.com/test/repo.git') | Out-Null
Invoke-Git @('remote', 'add', 'origin', 'https://github.com/test/repo.git') | Out-Null
Set-Content -LiteralPath (Join-Path $workRepository 'a.txt') -Value 'a'
Invoke-Git @('add', '.') | Out-Null
Invoke-Git @('commit', '-qm', 'chore: init') | Out-Null
Invoke-Git @('push', '-q', 'origin', 'main') | Out-Null

Write-Host "gh-tool tests ($ToolPath)"
try {
    Test-Case 'help lists the verbs' { $r = Invoke-Tool @('h'); Assert-Succeeds $r; Assert-True ($r.Text -match 'oo \[list\]') 'oo missing from help' }
    Test-Case 'version prints' { $r = Invoke-Tool @('ver'); Assert-Succeeds $r; Assert-True ($r.Text -match '\d+\.\d+\.\d+') 'no version' }
    Test-Case 'doctor passes without failures' { Assert-Succeeds (Invoke-Tool @('dr')) }
    Test-Case 'cm commits locally with an automatic message' {
        Set-Content -LiteralPath (Join-Path $workRepository 'b.txt') -Value 'b'
        Assert-Succeeds (Invoke-Tool @('cm'))
        Assert-True ((Invoke-Git @('log', '-1', '--format=%s')) -match 'b') 'message does not mention the file'
    }
    Test-Case 'oo undoes the last commit and keeps the changes' {
        Assert-Succeeds (Invoke-Tool @('oo', '--yes'))
        Assert-True (@(Invoke-Git @('log', '--oneline')).Count -eq 1) 'commit still there'
        Assert-True ((Invoke-Git @('status', '--porcelain')) -match 'b.txt') 'changes were lost'
        Invoke-Git @('reset', '-q', '--hard') | Out-Null
        Invoke-Git @('clean', '-fdq') | Out-Null
    }
    Test-Case 'a staged secret blocks the commit' {
        $fakeKey = 'AKIA' + 'ABCDEFGHIJKLMNOP'
        Set-Content -LiteralPath (Join-Path $workRepository 'leak.txt') -Value "key=$fakeKey"
        $r = Invoke-Tool @('cm')
        Assert-True ($r.ExitCode -ne 0) 'commit was not blocked'
        Assert-True ($r.Text -notmatch $fakeKey) 'secret was printed in full'
        Invoke-Git @('reset', '-q') | Out-Null
        Remove-Item -LiteralPath (Join-Path $workRepository 'leak.txt')
    }
    Test-Case 'node_modules is blocked, --allow-large overrides' {
        $folder = Join-Path $workRepository 'node_modules'
        New-Item -ItemType Directory -Path $folder | Out-Null
        Set-Content -LiteralPath (Join-Path $folder 'm.js') -Value 'x'
        Assert-True ((Invoke-Tool @('cm')).ExitCode -ne 0) 'not blocked'
        Invoke-Git @('reset', '-q') | Out-Null
        Assert-Succeeds (Invoke-Tool @('cm', '--allow-large'))
        Invoke-Git @('reset', '-q', '--hard', 'HEAD~1') | Out-Null
        Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue
    }
    Test-Case 'deleted branch comes back with oo' {
        Invoke-Git @('branch', 'topic') | Out-Null
        Assert-Succeeds (Invoke-Tool @('bd', 'topic', '--yes'))
        Assert-True (-not (Invoke-Git @('branch', '--list', 'topic'))) 'branch was not deleted'
        Assert-Succeeds (Invoke-Tool @('oo', '--yes'))
        Assert-True ([bool](Invoke-Git @('branch', '--list', 'topic'))) 'branch was not restored'
    }
    Test-Case 'stack adds a branch on top' {
        Assert-Succeeds (Invoke-Tool @('sk', 'layer-one'))
        Assert-True ((Invoke-Tool @('sk')).Text -match 'layer-one') 'stack not shown'
        Invoke-Git @('checkout', '-q', 'main') | Out-Null
    }
    Test-Case 'cf mine resolves a merge conflict' {
        Invoke-Git @('checkout', '-q', '-b', 'side') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'a.txt') -Value 'side'
        Invoke-Git @('commit', '-qam', 'side change') | Out-Null
        Invoke-Git @('checkout', '-q', 'main') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'a.txt') -Value 'main'
        Invoke-Git @('commit', '-qam', 'main change') | Out-Null
        & git -C $workRepository merge side 2>&1 | Out-Null
        Assert-Succeeds (Invoke-Tool @('cf', 'mine', '--yes'))
        Assert-True ((Get-Content -LiteralPath (Join-Path $workRepository 'a.txt') -Raw).Trim() -eq 'main') 'wrong side kept'
        Invoke-Git @('merge', '--abort') | Out-Null
    }
    Test-Case 'bp plans a release from conventional commits' {
        Invoke-Git @('tag', 'v1.0.0') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'c.txt') -Value 'c'
        Invoke-Git @('add', '.') | Out-Null
        Invoke-Git @('commit', '-qm', 'feat: add c') | Out-Null
        $r = Invoke-Tool @('bp', 'minor', '--dry-run')
        Assert-Succeeds $r
        Assert-True ($r.Text -match 'v1\.1\.0') 'next version not planned'
    }
    Test-Case 'vc writes a versioned lowercase body and changelog' {
        Set-Content -LiteralPath (Join-Path $workRepository 'a.txt') -Value 'seed'
        Invoke-Git @('commit', '-qam', 'v1.19.5 - seed') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'd.txt') -Value 'd'
        $r = Invoke-Tool @('vc', 'fix table widths', 'bug fixes: clipped 3-digit numbers; why: numbers were cut off', '--no-push')
        Assert-Succeeds $r
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'fix: table widths') 'subject not conventional'
        Assert-True ($log -match 'v1\.19\.6') 'patch version missing'
        Assert-True ($log -match 'bug fixes:') 'bug fixes section missing'
        Assert-True ($log -notmatch 'whats new:') 'empty section was not omitted'
        Assert-True ($log -cnotmatch '[A-Z]') 'generated message has uppercase'
        $changelog = Get-Content -LiteralPath (Join-Path $workRepository 'CHANGELOG.md') -Raw
        Assert-True ($changelog -match '## v1\.19\.6 \([0-9a-f]+\)') 'changelog header missing hash'
        Assert-True ($changelog -match 'bug fixes:') 'changelog section missing'
        Assert-True ($changelog -cnotmatch '[A-Z]') 'changelog has uppercase'
    }
    Test-Case 'vc bumps minor for features and auto-fills whats new' {
        Set-Content -LiteralPath (Join-Path $workRepository 'e.txt') -Value 'e'
        Assert-Succeeds (Invoke-Tool @('vc', 'add search box', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.20\.0') 'minor version missing'
        Assert-True ($log -match 'whats new:') 'auto whats new missing'
        Assert-True ($log -match '- add search box') 'auto item missing'
    }
    Test-Case 'vc counts patch versions sequentially through tens' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v1.29.9 - seq') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'seq1.txt') -Value '1'
        Assert-Succeeds (Invoke-Tool @('vc', 'fix first issue', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.29\.10\b') 'patch did not roll to 10'
        Set-Content -LiteralPath (Join-Path $workRepository 'seq2.txt') -Value '2'
        Assert-Succeeds (Invoke-Tool @('vc', 'fix second issue', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.29\.11\b') 'patch did not increment to 11'
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v1.39.9 - seq') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'seq3.txt') -Value '3'
        Assert-Succeeds (Invoke-Tool @('vc', 'add first feature', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.40\.0\b') 'minor did not roll to 40'
        Set-Content -LiteralPath (Join-Path $workRepository 'seq4.txt') -Value '4'
        Assert-Succeeds (Invoke-Tool @('vc', 'add second feature', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.41\.0\b') 'minor did not increment to 41'
    }
    Test-Case 'vc adds letter suffixes for hotfixes and parses them back' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v2.2.10 - hotseed') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'hot1.txt') -Value '1'
        Assert-Succeeds (Invoke-Tool @('vc', 'hotfix: tighten table padding', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.10a\b') 'hotfix did not add letter a'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot2.txt') -Value '2'
        Assert-Succeeds (Invoke-Tool @('vc', 'hotfix: tighten table border', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.10b\b') 'hotfix did not increment to b'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot3.txt') -Value '3'
        Assert-Succeeds (Invoke-Tool @('vc', 'micro fix: tighten table margin', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.10c\b') 'micro fix did not increment to c'
        $changelog = Get-Content -LiteralPath (Join-Path $workRepository 'CHANGELOG.md') -Raw
        Assert-True ($changelog -match '## v2\.2\.10c \([0-9a-f]+\)') 'lettered changelog entry missing'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot4.txt') -Value '4'
        Assert-Succeeds (Invoke-Tool @('vc', 'fix normal issue', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.11\b') 'patch after letter did not increment Z and drop letter'
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v2.2.20z - hotz') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'hot5.txt') -Value '5'
        Assert-Succeeds (Invoke-Tool @('vc', 'hotfix: roll over z', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.21\b') 'hotfix after z did not roll to next patch'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot6.txt') -Value '6'
        Assert-Succeeds (Invoke-Tool @('vc', 'add new panel', '--no-push'))
        $log = (Invoke-Git @('log', '-2', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.3\.0\b') 'minor after hotfix sequence wrong'
    }
    Test-Case 'up refuses a non-https address' { Assert-True ((Invoke-Tool @('up', 'ftp://example.com')).ExitCode -ne 0) 'accepted ftp' }
    Test-Case 'multi-repo runs a read-only verb' {
        Push-Location $workspace
        try {
            $env:GITHUB_TOKEN = 'fake-token-for-offline-tests'
            $text = & $shellPath -NoProfile -File $ToolPath 'mr' 'lo' 2>&1 | Out-String
            Assert-True ($text -match 'repositor') 'no multi-repo output'
        }
        finally { Pop-Location }
    }
}
finally {
    Set-Location $PSScriptRoot
    Remove-Item -LiteralPath $workspace -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host "$passed passed, $failed failed"
exit $failed
