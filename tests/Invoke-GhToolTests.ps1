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
param([string]$ToolPath = '')

if (-not $ToolPath) {
    $repositoryRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
    $ToolPath = Join-Path $repositoryRoot 'gh-tool.ps1'
}

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$shellPath = (Get-Process -Id $PID).Path
$shellExecutionPolicyArgs = @()
if ([System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT) { $shellExecutionPolicyArgs = @('-ExecutionPolicy', 'Bypass') }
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
        $env:GH_TOOL_NO_UPDATE_CHECK = '1'
        $text = & $shellPath -NoProfile @shellExecutionPolicyArgs -File $ToolPath @Arguments 2>&1 | Out-String
        return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Text = $text }
    }
    finally { Pop-Location }
}

function Invoke-ToolAt {
    param(
        [Parameter(Mandatory)][string]$ScriptPath,
        [Parameter(Mandatory)][string[]]$Arguments,
        [hashtable]$Environment = @{},
        [string]$WorkDirectory = $workRepository
    )
    Push-Location $WorkDirectory
    $saved = @{}
    try {
        foreach ($key in $Environment.Keys) {
            $saved[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
            [Environment]::SetEnvironmentVariable($key, [string]$Environment[$key], 'Process')
        }
        $env:GITHUB_TOKEN = 'fake-token-for-offline-tests'
        $env:GH_TOKEN = ''
        $env:GH_TOOL_API_URL = 'http://127.0.0.1:9'
        $env:GH_TOOL_NO_UPDATE_CHECK = '1'
        $text = & $shellPath -NoProfile @shellExecutionPolicyArgs -File $ScriptPath @Arguments 2>&1 | Out-String
        return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Text = $text }
    }
    finally {
        foreach ($key in $Environment.Keys) {
            [Environment]::SetEnvironmentVariable($key, $saved[$key], 'Process')
        }
        Pop-Location
    }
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
    $lines = @($Result.Text.Trim() -split "`r?`n")
    $tail = ($lines | Select-Object -Last 4) -join ' | '
    Assert-True ($Result.ExitCode -eq 0) "exit code $($Result.ExitCode): $tail"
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
    Test-Case 'cm runs the mandatory versioned commit template in one commit with changelog' {
        $baseCommit = [string](Invoke-Git @('rev-parse', 'HEAD'))
        Set-Content -LiteralPath (Join-Path $workRepository 'b.txt') -Value 'b'
        Assert-Succeeds (Invoke-Tool @('cm'))
        Assert-True (@(Invoke-Git @('log', '--oneline')).Count -eq 2) 'cm did not create exactly one versioned commit'
        Assert-True ((Invoke-Git @('log', '-1', '--format=%s')) -match 'b') 'message does not mention the file'
        $body = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($body -match '(?m)^v\d+\.\d+\.\d+[a-z]?$') 'version line missing from commit body'
        Assert-True ((Invoke-Git @('log', '-1', '--format=%s')) -notmatch '^docs\(changelog\)') 'separate changelog commit was created'
        Assert-True (Test-Path -LiteralPath (Join-Path $workRepository 'CHANGELOG.md')) 'changelog missing'
        $files = (Invoke-Git @('show', '--name-only', '--format=', 'HEAD')) -join "`n"
        Assert-True ($files -match '(?m)^b\.txt$') 'source change missing from versioned commit'
        Assert-True ($files -match '(?m)^CHANGELOG\.md$') 'changelog not in the same commit'
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $workRepository '.gh-tool-version.json'))) 'version state file should not be created'
        Invoke-Git @('reset', '-q', '--hard', $baseCommit) | Out-Null
        Invoke-Git @('clean', '-fdq') | Out-Null
    }
    Test-Case 'commit body must obey the versioned vc template' {
        Set-Content -LiteralPath (Join-Path $workRepository 'plain.txt') -Value 'plain'
        $bad = Invoke-Tool @('-m', 'fix: tighten something', '-a', '--no-push')
        Assert-True ($bad.ExitCode -ne 0) 'one-line commit was not rejected'
        Assert-True ($bad.Text -match 'versioned') 'missing versioned template hint'
        Invoke-Git @('reset', '-q') | Out-Null
        Remove-Item -LiteralPath (Join-Path $workRepository 'plain.txt')
    }
    Test-Case 'oo undoes the last commit and keeps the changes' {
        Set-Content -LiteralPath (Join-Path $workRepository 'u.txt') -Value 'u'
        Assert-Succeeds (Invoke-Tool @('-m', "fix: add undo test`n`nv0.0.1`n`nwhy:`n- prove undo keeps changes", '-a', '--no-push'))
        Assert-Succeeds (Invoke-Tool @('oo', '--yes'))
        Assert-True (@(Invoke-Git @('log', '--oneline')).Count -eq 1) 'commit still there'
        Assert-True ((Invoke-Git @('status', '--porcelain')) -match 'u.txt') 'changes were lost'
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
        $baseCommit = [string](Invoke-Git @('rev-parse', 'HEAD'))
        $folder = Join-Path $workRepository 'node_modules'
        New-Item -ItemType Directory -Path $folder | Out-Null
        Set-Content -LiteralPath (Join-Path $folder 'm.js') -Value 'x'
        Assert-True ((Invoke-Tool @('cm')).ExitCode -ne 0) 'not blocked'
        Invoke-Git @('reset', '-q') | Out-Null
        Assert-Succeeds (Invoke-Tool @('cm', '--allow-large'))
        Invoke-Git @('reset', '-q', '--hard', $baseCommit) | Out-Null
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
    Test-Case 'vc writes a versioned lowercase body and changelog in one commit' {
        Set-Content -LiteralPath (Join-Path $workRepository 'a.txt') -Value 'seed'
        Invoke-Git @('commit', '-qam', 'v1.19.5 - seed') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'd.txt') -Value 'd'
        $beforeCount = [int](Invoke-Git @('rev-list', '--count', 'HEAD'))
        $r = Invoke-Tool @('vc', 'fix table widths', 'bug fixes: clipped 3-digit numbers; why: numbers were cut off', '--no-push')
        Assert-Succeeds $r
        $afterCount = [int](Invoke-Git @('rev-list', '--count', 'HEAD'))
        Assert-True ($afterCount -eq ($beforeCount + 1)) "vc should create one commit, created $($afterCount - $beforeCount)"
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'fix: table widths') 'subject not conventional'
        Assert-True ($log -match 'v1\.19\.5d\b') 'small fix should map .50 to letter d'
        Assert-True ($log -match 'bug fixes:') 'bug fixes section missing'
        Assert-True ($log -notmatch 'whats new:') 'empty section was not omitted'
        Assert-True ($log -cnotmatch '[A-Z]') 'generated message has uppercase'
        $files = (Invoke-Git @('show', '--name-only', '--format=', 'HEAD')) -join "`n"
        Assert-True ($files -match '(?m)^d\.txt$') 'source change missing from vc commit'
        Assert-True ($files -match '(?m)^CHANGELOG\.md$') 'changelog not in vc commit'
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $workRepository '.gh-tool-version.json'))) 'state file should not be created'
        $changelog = [System.IO.File]::ReadAllText((Join-Path $workRepository 'CHANGELOG.md'))
        $equiv = [string][char]0x2261
        $star = [string][char]0x2B29
        $expectedChangelog = "# **$equiv CHANGELOG**`n`n---`n`n## [ v1.19.5d ]`n`n**$star bug fixes**`n`n- clipped 3-digit numbers`n`n**$star why**`n`n- numbers were cut off`n"
        Assert-True ($changelog -eq $expectedChangelog) "changelog does not match template: $changelog"
        Assert-True ($changelog -notmatch '## \[[^\]]*\] .*[0-9a-f]{7}') 'changelog should not carry a commit hash'
        $changelogBody = (@($changelog -split "`n") | Select-Object -Skip 1) -join "`n"
        Assert-True ($changelogBody -cnotmatch '[A-Z]') 'changelog body has uppercase'
    }
    Test-Case 'vc bumps patch for one feature and auto-fills whats new' {
        Set-Content -LiteralPath (Join-Path $workRepository 'e.txt') -Value 'e'
        $r = Invoke-Tool @('vc', 'add search box', '--no-push')
        Assert-Succeeds $r
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.19\.6\b') 'single feature should bump patch, not minor'
        Assert-True ($log -match 'whats new:') 'auto whats new missing'
        Assert-True ($log -match '- add search box') 'auto item missing'
        Assert-True ($r.Text -match '4\.50/100\.00 toward next minor') 'expected 4.5 accumulated points derived from changelog'
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $workRepository '.gh-tool-version.json'))) 'state file should not be created'
    }
    Test-Case 'vc counts patch versions sequentially through tens' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v1.29.9 - seq') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'seq1.txt') -Value '1'
        Assert-Succeeds (Invoke-Tool @('vc', 'add first panel', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.29\.10\b') 'patch did not roll to 10'
        Set-Content -LiteralPath (Join-Path $workRepository 'seq2.txt') -Value '2'
        Assert-Succeeds (Invoke-Tool @('vc', 'add second panel', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.29\.11\b') 'patch did not increment to 11'
    }
    Test-Case 'vc derives accumulated points from changelog and bumps minor at one hundred' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v1.39.9 - seq') | Out-Null
        $equiv = [string][char]0x2261
        $star = [string][char]0x2B29
        $maxItem = 'one two three four five six seven eight'
        $newLines = @()
        for ($n = 0; $n -lt 11; $n++) { $newLines += "- $maxItem" }
        $seedChangelog = @(
            "# **$equiv CHANGELOG**", '', '---', '', '## [ v1.39.9 ]', '',
            "**$star whats new**", ''
        ) + $newLines + @(
            '', "**$star ui**", '', "- $maxItem",
            '', "**$star perf**", '', '- one two three four five',
            '', "**$star refactor**", '', "- $maxItem", ''
        )
        [System.IO.File]::WriteAllText((Join-Path $workRepository 'CHANGELOG.md'), ($seedChangelog -join "`n"), [System.Text.UTF8Encoding]::new($false))
        $seedText = [System.IO.File]::ReadAllText((Join-Path $workRepository 'CHANGELOG.md'))
        Assert-True ($seedText -match 'v1\.39\.9') 'seed changelog missing'
        Set-Content -LiteralPath (Join-Path $workRepository 'seq3.txt') -Value '3'
        $first = Invoke-Tool @('vc', 'add first feature', '--no-push')
        Assert-Succeeds $first
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.39\.10\b') 'first feature should bump patch below threshold'
        Assert-True ($first.Text -match '99\.00/100\.00 toward next minor') 'expected 99.0 accumulated points derived from changelog'
        Set-Content -LiteralPath (Join-Path $workRepository 'seq4.txt') -Value '4'
        $second = Invoke-Tool @('vc', 'add second feature', '--no-push')
        Assert-Succeeds $second
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.40\.0\b') 'second feature should reach one hundred points and bump minor'
        Assert-True ($second.Text -match '3\.00/100\.00 toward next minor') 'minor bump should carry 3.0 points in derived state'
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $workRepository '.gh-tool-version.json'))) 'state file should not be created'
    }
    Test-Case 'vc ignores and removes legacy point state file' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v1.49.9 - seq') | Out-Null
        $legacyState = "{`n  `"version`": `"1.49.9`",`n  `"points`": 120.40`n}`n"
        [System.IO.File]::WriteAllText((Join-Path $workRepository '.gh-tool-version.json'), $legacyState, [System.Text.UTF8Encoding]::new($false))
        Set-Content -LiteralPath (Join-Path $workRepository 'seq-legacy.txt') -Value 'legacy'
        $r = Invoke-Tool @('vc', 'add legacy feature', '--no-push')
        Assert-Succeeds $r
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v1\.49\.10\b') 'legacy state should reset and bump patch'
        Assert-True ($r.Text -match '4\.00/100\.00 toward next minor') 'legacy state file should be ignored; points should derive from changelog'
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $workRepository '.gh-tool-version.json'))) 'legacy state file should be removed'
    }
    Test-Case 'vc explains and recalculates points without committing' {
        $beforeHead = (Invoke-Git @('rev-parse', 'HEAD')) -join ''
        $explain = Invoke-Tool @('vc', '--explain')
        Assert-Succeeds $explain
        Assert-True ($explain.Text -match 'Commit points derived from CHANGELOG\.md') 'explain header missing'
        Assert-True ($explain.Text -match 'Accumulated: \d+\.\d\d/100\.00 toward next minor') 'explain accumulated line missing'
        Assert-True ($explain.Text -match 'legacy feature|add search box') 'explain did not list changelog items'
        Assert-True ($explain.Text -match 'no state file is needed' -eq $false) 'explain should not claim recalculation'
        $recalc = Invoke-Tool @('vc', '--explain-points', '--recalc')
        Assert-Succeeds $recalc
        Assert-True ($recalc.Text -match 'Recalculated from \d+ changelog release entr') 'recalc summary missing'
        $afterHead = (Invoke-Git @('rev-parse', 'HEAD')) -join ''
        Assert-True ($beforeHead -eq $afterHead) 'explain/recalc created a commit'
    }
    Test-Case 'vc adds letter suffixes for hotfixes and parses them back' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v2.2.10 - hotseed') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'hot1.txt') -Value '1'
        Assert-Succeeds (Invoke-Tool @('vc', 'hotfix: tighten table padding', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.10d\b') 'hotfix .50 points should map to letter d'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot2.txt') -Value '2'
        Assert-Succeeds (Invoke-Tool @('vc', 'hotfix: tighten table border', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.10e\b') 'repeated hotfix should advance to next letter e'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot3.txt') -Value '3'
        Assert-Succeeds (Invoke-Tool @('vc', 'micro fix: tighten table margin', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.10f\b') 'micro fix should advance to next letter f'
        $changelog = [System.IO.File]::ReadAllText((Join-Path $workRepository 'CHANGELOG.md'))
        Assert-True ($changelog -match '(?m)^## \[ v2\.2\.10f \]$') 'lettered changelog entry missing'
        Assert-True ($changelog -match '(?m)^## \[ v2\.2\.10e \]$') 'previous changelog entry missing'
        Assert-True ($changelog -match '(?m)^---$') 'changelog separator missing'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot4.txt') -Value '4'
        Assert-Succeeds (Invoke-Tool @('vc', 'add normal panel', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.11\b') 'patch after letter did not increment Z and drop letter'
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v2.2.20z - hotz') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'hot5.txt') -Value '5'
        Assert-Succeeds (Invoke-Tool @('vc', 'hotfix: roll over z', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.21\b') 'hotfix after z did not roll to next patch'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot6.txt') -Value '6'
        Assert-Succeeds (Invoke-Tool @('vc', 'add new panel', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.22\b') 'feature below threshold after hotfix should bump patch'
        Set-Content -LiteralPath (Join-Path $workRepository 'hot7.txt') -Value '7'
        Assert-Succeeds (Invoke-Tool @('vc', 'hotfix: tighten edge', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.22d\b') 'hotfix after patch should map .50 points to letter d'
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v2.2.30g - hotg') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'hot8.txt') -Value '8'
        Assert-Succeeds (Invoke-Tool @('vc', 'hotfix: roll over g', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.2\.31\b') 'hotfix after g did not roll to next patch'
    }
    Test-Case 'vc uses patch letters automatically for releases under one point' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v2.5.0 - seq') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'auto1.txt') -Value '1'
        Assert-Succeeds (Invoke-Tool @('vc', 'fix: tighten edge', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.5\.0d\b') 'small fix .50 should map to letter d'
        Set-Content -LiteralPath (Join-Path $workRepository 'auto2.txt') -Value '2'
        Assert-Succeeds (Invoke-Tool @('vc', 'fix: tighten border', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.5\.0e\b') 'second small fix should advance to letter e'
        Set-Content -LiteralPath (Join-Path $workRepository 'auto3.txt') -Value '3'
        Assert-Succeeds (Invoke-Tool @('vc', 'fix: tighten table layout for wrapped rows and clipped columns', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v2\.5\.1\b') 'release worth at least one point should bump numeric patch'
    }
    Test-Case 'vc combines a numeric patch bump with the fractional letter' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v3.0.0 - frac') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'frac1.txt') -Value 'frac1'
        $r = Invoke-Tool @('vc', 'feat: add reporting dashboard', 'whats new: six word item for reporting dashboard; bug fixes: short fix', '--no-push')
        Assert-Succeeds $r
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v3\.0\.1d\b') '6.50 points should bump patch and map .50 to letter d'
        Assert-True ($log -match 'whats new:') 'whats new section missing'
        Assert-True ($r.Text -match '6\.50/100\.00 toward next minor') 'expected 6.5 accumulated points derived from changelog'
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $workRepository '.gh-tool-version.json'))) 'state file should not be created'
    }
    Test-Case 'vc maps fractional bands a-g' {
        Invoke-Git @('commit', '-q', '--allow-empty', '-m', 'v3.1.0 - band') | Out-Null
        Set-Content -LiteralPath (Join-Path $workRepository 'band1.txt') -Value 'band1'
        Assert-Succeeds (Invoke-Tool @('vc', 'fix: add coverage', 'bug fixes: short fix; test: short test', '--no-push'))
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        Assert-True ($log -match 'v3\.1\.0f\b') '0.75 points should map to letter f'
    }
    Test-Case 'vc keeps a conventional title short and puts section details in the body' {
        Set-Content -LiteralPath (Join-Path $workRepository 'concise.txt') -Value 'concise'
        $r = Invoke-Tool @('vc', 'feat: add search box', 'whats new: quick filter; why: faster lookup', '--no-push')
        Assert-Succeeds $r
        $log = (Invoke-Git @('log', '-1', '--format=%B')) -join "`n"
        $title = ($log -split "`r?`n")[0]
        Assert-True ($title -eq 'feat: add search box') "title was not concise: $title"
        Assert-True ($log -match 'whats new:\r?\n- quick filter') 'section detail missing from body'
        Assert-True ($log -match 'why:\r?\n- faster lookup') 'why detail missing from body'
    }
    Test-Case 'up refuses a non-https address' { Assert-True ((Invoke-Tool @('up', 'ftp://example.com')).ExitCode -ne 0) 'accepted ftp' }
    Test-Case 'up reports a newer version without replacing files' {
        $updateFile = Join-Path $workspace 'up-check-constants.txt'
        Set-Content -LiteralPath $updateFile -Value "`$TOOL_VERSION = '9.9.9'" -Encoding UTF8
        $before = [System.IO.File]::ReadAllText($ToolPath)
        $result = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('up') -Environment @{ GH_TOOL_UPDATE_FILE = $updateFile }
        Assert-Succeeds $result
        Assert-True ($result.Text -match '9\.9\.9') 'up did not report the newer version'
        Assert-True ([System.IO.File]::ReadAllText($ToolPath) -eq $before) 'up without --apply changed the tool files'
    }
    Test-Case 'skill lists, installs, and reports paths in a temporary agent home' {
        $skillHome = Join-Path $workspace 'skill-home'
        $skillSource = Join-Path $toolCopyDirectory 'SKILL.md'
        if (-not (Test-Path -LiteralPath $skillSource -PathType Leaf)) {
            Set-Content -LiteralPath $skillSource -Value "Location: C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1`nRoot: C:\Users\ADMIN\Projects\.opencode\gh-tool" -Encoding UTF8
        }
        $envMap = @{ GH_TOOL_SKILL_HOME = $skillHome }
        $list = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('skill', 'list') -Environment $envMap
        Assert-Succeeds $list
        Assert-True ($list.Text -match 'OpenCode') 'skill list does not mention OpenCode'

        $install = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('skill', 'install', 'opencode') -Environment $envMap
        Assert-Succeeds $install
        $installedPath = Join-Path (Join-Path (Join-Path (Join-Path $skillHome '.opencode') 'skills') 'gh-tool') 'SKILL.md'
        Assert-True (Test-Path -LiteralPath $installedPath -PathType Leaf) 'skill file was not installed'
        $installedText = [System.IO.File]::ReadAllText($installedPath)
        Assert-True ($installedText.Contains($ToolPath)) 'installed SKILL.md does not point at this tool'
        Assert-True (-not $installedText.Contains('C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1')) 'old placeholder path left in SKILL.md'

        $pathResult = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('skill', 'path', 'opencode') -Environment $envMap
        Assert-Succeeds $pathResult
        Assert-True ($pathResult.Text.Trim().EndsWith('SKILL.md')) 'skill path output is not a file path'
    }
    Test-Case 'up --apply replaces tool files, keeps data files, and re-patches SKILL.md' {
        $updateToolDir = Join-Path $workspace 'update-tool'
        New-Item -ItemType Directory -Path $updateToolDir | Out-Null
        Copy-Item -LiteralPath $ToolPath -Destination $updateToolDir
        Copy-Item -LiteralPath (Join-Path $toolCopyDirectory 'gh-tool') -Destination $updateToolDir -Recurse

        $sourceRoot = Join-Path $workspace 'update-source'
        New-Item -ItemType Directory -Path $sourceRoot | Out-Null
        Copy-Item -LiteralPath $ToolPath -Destination $sourceRoot
        Copy-Item -LiteralPath (Join-Path $toolCopyDirectory 'gh-tool') -Destination $sourceRoot -Recurse

        $constantsPath = Join-Path (Join-Path $sourceRoot 'gh-tool') '01-constants.ps1'
        $constants = [System.IO.File]::ReadAllText($constantsPath)
        $constants = $constants -replace '\$TOOL_VERSION = ''[^'']+''', '$TOOL_VERSION = ''9.9.9'''
        [System.IO.File]::WriteAllText($constantsPath, $constants)
        $bundlePath = Join-Path $sourceRoot 'gh-tool.ps1'
        $bundle = [System.IO.File]::ReadAllText($bundlePath)
        $bundle = $bundle -replace '\$TOOL_VERSION = ''[^'']+''', '$TOOL_VERSION = ''9.9.9'''
        [System.IO.File]::WriteAllText($bundlePath, $bundle)
        Set-Content -LiteralPath (Join-Path $sourceRoot 'SKILL.md') -Value 'Location: C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1'

        $zipRoot = Join-Path $workspace 'zip-root'
        $zipTop = Join-Path $zipRoot 'gh-tool-main'
        New-Item -ItemType Directory -Path $zipTop -Force | Out-Null
        Copy-Item -Path (Join-Path $sourceRoot '*') -Destination $zipTop -Recurse
        $zipPath = Join-Path $workspace 'update.zip'
        Compress-Archive -Path $zipTop -DestinationPath $zipPath -Force

        $updateFile = Join-Path $workspace 'update-constants.txt'
        Set-Content -LiteralPath $updateFile -Value "`$TOOL_VERSION = '9.9.9'" -Encoding UTF8

        $dataFiles = @('gh-accounts.json', 'gh-accounts.backup.json', 'gh-tool.state.json', 'gh-tool.journal.json')
        foreach ($name in $dataFiles) {
            Set-Content -LiteralPath (Join-Path $updateToolDir $name) -Value '{"keep":true}'
        }
        $skillHome = Join-Path $workspace 'update-skill-home'
        $installedSkill = Join-Path (Join-Path (Join-Path (Join-Path $skillHome '.opencode') 'skills') 'gh-tool') 'SKILL.md'
        New-Item -ItemType Directory -Path (Split-Path -Parent $installedSkill) -Force | Out-Null
        Set-Content -LiteralPath $installedSkill -Value 'old skill'

        $envMap = @{
            GH_TOOL_UPDATE_FILE    = $updateFile
            GH_TOOL_UPDATE_ZIP_URL = $zipPath
            GH_TOOL_SKILL_HOME     = $skillHome
        }
        $updateToolScript = Join-Path $updateToolDir 'gh-tool.ps1'
        $beforeDryRun = [System.IO.File]::ReadAllText($updateToolScript)
        $dryRun = Invoke-ToolAt -ScriptPath $updateToolScript -Arguments @('up', '--apply', '--dry-run') -Environment $envMap
        Assert-Succeeds $dryRun
        Assert-True ([System.IO.File]::ReadAllText($updateToolScript) -eq $beforeDryRun) 'dry run changed the tool files'

        $apply = Invoke-ToolAt -ScriptPath $updateToolScript -Arguments @('up', '--apply') -Environment $envMap
        Assert-Succeeds $apply
        Assert-True ([System.IO.File]::ReadAllText($updateToolScript) -match "TOOL_VERSION = '9\.9\.9'") 'tool files were not updated'
        foreach ($name in $dataFiles) {
            $dataPath = Join-Path $updateToolDir $name
            Assert-True ((Test-Path -LiteralPath $dataPath -PathType Leaf) -and ([System.IO.File]::ReadAllText($dataPath) -match 'keep')) "data file $name was lost"
        }
        $patchedSkill = [System.IO.File]::ReadAllText((Join-Path $updateToolDir 'SKILL.md'))
        Assert-True ($patchedSkill.Contains($updateToolScript)) 'SKILL.md was not re-patched'
        $refreshedSkill = [System.IO.File]::ReadAllText($installedSkill)
        Assert-True ($refreshedSkill.Contains($updateToolScript)) 'installed skill copy was not refreshed'
    }
    Test-Case 'in dry-run plans a new project' {
        $newProjectDir = Join-Path $workspace 'new-project'
        New-Item -ItemType Directory -Path $newProjectDir | Out-Null
        $r = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('in', 'demo-project', 'node', '--dry-run') -WorkDirectory $newProjectDir
        Assert-Succeeds $r
        Assert-True ($r.Text -match 'demo-project') 'project name missing from the plan'
        Assert-True ($r.Text -match 'node') 'gitignore template missing from the plan'
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $newProjectDir '.git'))) 'dry run initialized a repository'
    }
    Test-Case 'ab creates an encrypted backup and restores accounts' {
        $backupToolDir = Join-Path $workspace 'backup-tool'
        New-Item -ItemType Directory -Path $backupToolDir | Out-Null
        Copy-Item -LiteralPath $ToolPath -Destination $backupToolDir
        Copy-Item -LiteralPath (Join-Path (Split-Path -Parent $ToolPath) 'gh-tool') -Destination $backupToolDir -Recurse
        $backupToolScript = Join-Path $backupToolDir 'gh-tool.ps1'
        $syntheticAccounts = Join-Path $backupToolDir 'gh-accounts.json'
        $syntheticToken = 'fixture-' + 'value-123456'
        $fixture = [ordered]@{
            default  = 'a1'
            accounts = @([ordered]@{ id = 'a1'; login = 'tester'; token = $syntheticToken; gitName = 'T'; gitEmail = 't@example.com' })
        }
        Set-Content -LiteralPath $syntheticAccounts -Value ($fixture | ConvertTo-Json -Depth 5) -Encoding UTF8
        $backupPath = Join-Path $workspace 'accounts-backup.json'
        $envMap = @{ GH_TOOL_BACKUP_PASSWORD = 'test-password-123'; GH_TOOL_NO_LAUNCHER_PROMPT = '1' }
        $created = Invoke-ToolAt -ScriptPath $backupToolScript -Arguments @('ab', 'backup', $backupPath) -Environment $envMap -WorkDirectory $workspace
        Assert-Succeeds $created
        Assert-True (Test-Path -LiteralPath $backupPath -PathType Leaf) 'backup file was not created'
        Assert-True (-not ([System.IO.File]::ReadAllText($backupPath).Contains($syntheticToken))) 'backup contains the plain token'
        Remove-Item -LiteralPath $syntheticAccounts -Force
        $restored = Invoke-ToolAt -ScriptPath $backupToolScript -Arguments @('ab', 'restore', $backupPath, '--yes') -Environment $envMap -WorkDirectory $workspace
        Assert-Succeeds $restored
        Assert-True (Test-Path -LiteralPath $syntheticAccounts -PathType Leaf) 'accounts file was not restored'
        $restoredText = [System.IO.File]::ReadAllText($syntheticAccounts)
        Assert-True ($restoredText.Contains('"a1"') -and $restoredText.Contains('tester')) 'restored accounts are missing data'
    }
    Test-Case 'hk installs and removes the secret-scan pre-commit hook' {
        $envMap = @{ GH_TOOL_NO_LAUNCHER_PROMPT = '1' }
        $installed = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('hk', 'install') -Environment $envMap
        Assert-Succeeds $installed
        $hookPath = Join-Path (Join-Path (Join-Path $workRepository '.git') 'hooks') 'pre-commit'
        Assert-True ((Test-Path -LiteralPath $hookPath -PathType Leaf) -and ([System.IO.File]::ReadAllText($hookPath).Contains('gh-tool-secret-scan-hook'))) 'hook was not installed'
        $status = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('hk', 'status') -Environment $envMap
        Assert-Succeeds $status
        Assert-True ($status.Text -match 'installed') 'status did not report the installed hook'
        $removed = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('hk', 'remove') -Environment $envMap
        Assert-Succeeds $removed
        Assert-True (-not (Test-Path -LiteralPath $hookPath)) 'hook was not removed'
    }
    Test-Case 'gw creates, lists, and removes a worktree beside the repository' {
        $envMap = @{ GH_TOOL_NO_LAUNCHER_PROMPT = '1' }
        $worktreePath = Join-Path (Join-Path $workspace 'work-worktrees') 'feature-wt'
        $dryRun = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('gw', 'add', 'feature-wt', '--dry-run') -Environment $envMap
        Assert-Succeeds $dryRun
        Assert-True ($dryRun.Text -match 'work-worktrees') 'dry run did not show the default worktree path'
        Assert-True (-not (Test-Path -LiteralPath $worktreePath)) 'dry run created the worktree'

        $added = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('gw', 'feature-wt') -Environment $envMap
        Assert-Succeeds $added
        Assert-True (Test-Path -LiteralPath (Join-Path $worktreePath '.git')) 'worktree was not created at the default path'

        $listed = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('gw', 'list') -Environment $envMap
        Assert-Succeeds $listed
        Assert-True ($listed.Text -match 'feature-wt') 'worktree missing from the list'

        $removed = Invoke-ToolAt -ScriptPath $ToolPath -Arguments @('gw', 'remove', 'feature-wt') -Environment $envMap
        Assert-Succeeds $removed
        Assert-True (-not (Test-Path -LiteralPath $worktreePath)) 'worktree folder was not removed'
    }
    Test-Case 'push pushes the current branch without committing' {
        $beforeHead = (Invoke-Git @('rev-parse', 'HEAD')) -join ''
        $dry = Invoke-Tool @('push', '--dry-run')
        Assert-Succeeds $dry
        $pushed = Invoke-Tool @('ps')
        Assert-Succeeds $pushed
        $remoteHead = (& git -C $bareRepository rev-parse main) -join ''
        Assert-True ($beforeHead -eq $remoteHead) 'remote main does not match local HEAD after push'
        $afterHead = (Invoke-Git @('rev-parse', 'HEAD')) -join ''
        Assert-True ($beforeHead -eq $afterHead) 'push created a commit'
    }
    Test-Case 'account selection matches repository owner and warns on mismatch' {
        $accountToolDir = Join-Path $workspace 'account-tool'
        New-Item -ItemType Directory -Path $accountToolDir | Out-Null
        Copy-Item -LiteralPath $ToolPath -Destination $accountToolDir
        Copy-Item -LiteralPath (Join-Path (Split-Path -Parent $ToolPath) 'gh-tool') -Destination $accountToolDir -Recurse
        $accountToolScript = Join-Path $accountToolDir 'gh-tool.ps1'
        $accountsPath = Join-Path $accountToolDir 'gh-accounts.json'
        $fixture = [ordered]@{
            default  = 'a1'
            accounts = @(
                [ordered]@{ id = 'a1'; login = 'other'; token = 'fixture-token-a1'; gitName = 'A'; gitEmail = 'a@example.com' },
                [ordered]@{ id = 'test'; login = 'test'; token = 'fixture-token-test'; gitName = 'T'; gitEmail = 't@example.com' }
            )
        }
        Set-Content -LiteralPath $accountsPath -Value ($fixture | ConvertTo-Json -Depth 5) -Encoding UTF8
        $envMap = @{ GH_TOOL_NO_LAUNCHER_PROMPT = '1' }
        $matched = Invoke-ToolAt -ScriptPath $accountToolScript -Arguments @('vc', '--explain') -Environment $envMap
        Assert-Succeeds $matched
        Assert-True ($matched.Text -match "Using account 'test' because it matches repository owner 'test'") 'owner-matched account was not selected'
        Assert-True ($matched.Text -match "as account 'test'") 'owner-matched account token was not used'

        $mismatchFixture = [ordered]@{
            default  = 'a1'
            accounts = @([ordered]@{ id = 'a1'; login = 'other'; token = 'fixture-token-a1'; gitName = 'A'; gitEmail = 'a@example.com' })
        }
        Set-Content -LiteralPath $accountsPath -Value ($mismatchFixture | ConvertTo-Json -Depth 5) -Encoding UTF8
        $mismatch = Invoke-ToolAt -ScriptPath $accountToolScript -Arguments @('vc', '--explain') -Environment $envMap
        Assert-Succeeds $mismatch
        Assert-True ($mismatch.Text -match "does not match active account 'a1'") 'account mismatch warning missing'
    }
    Test-Case 'multi-repo runs a read-only verb' {
        Push-Location $workspace
        try {
            $env:GITHUB_TOKEN = 'fake-token-for-offline-tests'
            $text = & $shellPath -NoProfile @shellExecutionPolicyArgs -File $ToolPath 'mr' 'lo' 2>&1 | Out-String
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
