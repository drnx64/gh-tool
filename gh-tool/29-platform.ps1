# ----------------------------------------------------------------------------
# GitHub platform coverage: workflows, checks, releases, metadata, projects,
# secrets/variables, search, raw API, JSON/compact output, caching, dry-run.
# ----------------------------------------------------------------------------
# Loaded after the original quick actions so the new verbs extend the registry
# without disturbing the commit/review workflows.

$script:GhResult = $null

$GH_TOOL_VERB_SCOPES = @(
    @{ Verb = 'run list/view/logs/watch'; Scopes = 'repo (classic) or Actions: read + Contents: read (fine-grained)' }
    @{ Verb = 'run dispatch/cancel/rerun'; Scopes = 'repo (classic) or Actions: write (fine-grained)' }
    @{ Verb = 'checks / pr --checks / pr --watch'; Scopes = 'repo (classic) or Checks: read + Commit statuses: read (fine-grained)' }
    @{ Verb = 'release list/view'; Scopes = 'repo (classic) or Contents: read (fine-grained)' }
    @{ Verb = 'release create/delete'; Scopes = 'repo (classic) or Contents: write (fine-grained)' }
    @{ Verb = 'labels list'; Scopes = 'repo (classic) or Issues: read (fine-grained)' }
    @{ Verb = 'labels create/edit/delete'; Scopes = 'repo (classic) or Issues: write (fine-grained)' }
    @{ Verb = 'milestones list/view'; Scopes = 'repo (classic) or Issues: read (fine-grained)' }
    @{ Verb = 'milestones create/edit/delete'; Scopes = 'repo (classic) or Issues: write (fine-grained)' }
    @{ Verb = 'projects list/view'; Scopes = 'repo (classic) or Projects: read (fine-grained); org read for org-owned projects' }
    @{ Verb = 'projects add/remove'; Scopes = 'repo (classic) or Projects: write (fine-grained); org write for org-owned projects' }
    @{ Verb = 'secrets list'; Scopes = 'repo (classic) or Secrets: read (fine-grained); admin:org for --org' }
    @{ Verb = 'secrets set/delete'; Scopes = 'repo (classic) or Secrets: write (fine-grained); admin:org for --org' }
    @{ Verb = 'vars list/view'; Scopes = 'repo (classic) or Variables: read (fine-grained); admin:org for --org' }
    @{ Verb = 'vars set/delete'; Scopes = 'repo (classic) or Variables: write (fine-grained); admin:org for --org' }
    @{ Verb = 'search repos/code/issues/prs'; Scopes = 'public read; repo scope for private results, code search needs repo access' }
    @{ Verb = 'api'; Scopes = 'whatever the endpoint needs; repo scope covers most repository calls' }
)

$GH_TOOL_VERB_EXAMPLES = @{
    run = @(
        'run list',
        'run view 123456789',
        'run logs 123456789',
        'run dispatch ci.yml --ref main --inputs key=value',
        'run watch 123456789 --timeout 900',
        'run cancel 123456789',
        'run rerun 123456789'
    )
    checks = @(
        'checks',
        'checks 42',
        'checks commit main',
        'checks --watch --timeout 900'
    )
    pr = @(
        'pr --checks',
        'pr --watch --timeout 900',
        'pr my new pull request'
    )
    release = @(
        'release list',
        'release view v1.2.0',
        'release create v1.2.0 --title "Version 1.2.0" --notes "Highlights"',
        'release create v1.2.0 --prerelease',
        'release delete v1.2.0 --yes'
    )
    rel = @(
        'rel v1.2.0'
    )
    labels = @(
        'labels list',
        'labels create bug --color d73a4a --description "Something is broken"',
        'labels edit bug --new-name defect --color b60205',
        'labels delete defect --yes'
    )
    milestones = @(
        'milestones list',
        'milestones view 1',
        'milestones create "v3.0" --description "Next major" --due-on 2027-01-31T00:00:00Z',
        'milestones edit 1 --title "v3.0.1"',
        'milestones delete 1 --yes'
    )
    projects = @(
        'projects list',
        'projects view 1',
        'projects add 1 https://github.com/owner/repo/issues/2',
        'projects remove 1 PVTI_item_id'
    )
    secrets = @(
        'secrets list',
        'secrets list --org my-org',
        'secrets set NPM_TOKEN --value s3cret',
        'secrets delete NPM_TOKEN --yes'
    )
    vars = @(
        'vars list',
        'vars view NODE_ENV',
        'vars set NODE_ENV --value production',
        'vars set NODE_ENV --value staging --org my-org',
        'vars delete NODE_ENV --yes'
    )
    search = @(
        'search repos gh-tool language:PowerShell',
        'search code "New-ToolException" repo:drnx64/gh-tool',
        'search issues "rate limit"',
        'search prs "dry run" --owner drnx64'
    )
    api = @(
        'api rate_limit',
        'api repos/OWNER/REPO/issues --method GET',
        'api repos/OWNER/REPO/issues --method POST --body "{\"title\":\"Hello\"}"'
    )
}

function Set-GhResult {
    param(
        [Parameter(Mandatory)][string]$Verb,
        $Data = $null,
        [string]$Next = '',
        [string[]]$Fields = @()
    )
    $script:GhResult = [pscustomobject]@{
        Verb   = $Verb
        Data   = $Data
        Next   = $Next
        Fields = [string[]]@($Fields)
    }
}

function ConvertTo-GhToon {
    param(
        [AllowNull()]$Value,
        [int]$Indent = 0
    )
    $pad = ' ' * $Indent
    if ($null -eq $Value) { return 'null' }
    if ($Value -is [string]) {
        if ($Value -match '[\r\n]' -or $Value.Length -gt 80) { return ($Value | ConvertTo-Json -Compress) }
        return $Value
    }
    if ($Value -is [bool]) { return ([string]$Value).ToLowerInvariant() }
    if ($Value -is [int] -or $Value -is [long] -or $Value -is [double] -or $Value -is [decimal]) { return [string]$Value }

    $lines = [System.Collections.Generic.List[string]]::new()
    if ($Value -is [System.Collections.IDictionary]) {
        foreach ($key in $Value.Keys) {
            $item = $Value[$key]
            if ($null -eq $item) { $lines.Add("$pad${key}: null") }
            elseif ($item -is [string] -or $item -is [bool] -or $item -is [ValueType]) {
                $lines.Add("$pad${key}: $(ConvertTo-GhToon -Value $item -Indent ($Indent + 2))")
            }
            elseif ($item -is [System.Collections.IEnumerable] -and -not ($item -is [System.Collections.IDictionary])) {
                $array = @($item)
                if ($array.Count -eq 0) { $lines.Add("$pad${key}: []") }
                else {
                    $lines.Add("$pad${key}[$($array.Count)]:")
                    foreach ($entry in $array) {
                        if ($entry -is [string] -or $entry -is [bool] -or $entry -is [ValueType] -or $null -eq $entry) {
                            $lines.Add("$pad  - $(ConvertTo-GhToon -Value $entry -Indent 0)")
                        }
                        else {
                            $lines.Add("$pad  -")
                            $lines.Add((ConvertTo-GhToon -Value $entry -Indent ($Indent + 4)))
                        }
                    }
                }
            }
            else {
                $lines.Add("$pad${key}:")
                $lines.Add((ConvertTo-GhToon -Value $item -Indent ($Indent + 2)))
            }
        }
        return ($lines -join "`n")
    }

    if ($Value -is [System.Collections.IEnumerable]) {
        $array = @($Value)
        foreach ($entry in $array) {
            if ($entry -is [string] -or $entry -is [bool] -or $entry -is [ValueType] -or $null -eq $entry) {
                $lines.Add("$pad- $(ConvertTo-GhToon -Value $entry -Indent 0)")
            }
            else {
                $lines.Add("$pad-")
                $lines.Add((ConvertTo-GhToon -Value $entry -Indent ($Indent + 2)))
            }
        }
        return ($lines -join "`n")
    }

    if ($Value -is [psobject]) {
        foreach ($property in $Value.PSObject.Properties) {
            $item = $property.Value
            if ($null -eq $item) { $lines.Add("$pad$($property.Name): null") }
            elseif ($item -is [string] -or $item -is [bool] -or $item -is [ValueType]) {
                $lines.Add("$pad$($property.Name): $(ConvertTo-GhToon -Value $item -Indent ($Indent + 2))")
            }
            elseif ($item -is [System.Collections.IEnumerable] -and -not ($item -is [System.Collections.IDictionary])) {
                $array = @($item)
                if ($array.Count -eq 0) { $lines.Add("$pad$($property.Name): []") }
                else {
                    $lines.Add("$pad$($property.Name)[$($array.Count)]:")
                    foreach ($entry in $array) {
                        if ($entry -is [string] -or $entry -is [bool] -or $entry -is [ValueType] -or $null -eq $entry) {
                            $lines.Add("$pad  - $(ConvertTo-GhToon -Value $entry -Indent 0)")
                        }
                        else {
                            $lines.Add("$pad  -")
                            $lines.Add((ConvertTo-GhToon -Value $entry -Indent ($Indent + 4)))
                        }
                    }
                }
            }
            else {
                $lines.Add("$pad$($property.Name):")
                $lines.Add((ConvertTo-GhToon -Value $item -Indent ($Indent + 2)))
            }
        }
        return ($lines -join "`n")
    }
    return [string]$Value
}

function Write-GhStructuredResult {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)]$Options
    )
    $ok = ($Report.ExitCode -eq 0)
    $verb = if ($script:GhResult -and $script:GhResult.Verb) { [string]$script:GhResult.Verb }
            elseif ($Options.Action) { [string]$Options.Action }
            else { 'command' }
    $payload = [ordered]@{
        ok   = $ok
        verb = $verb
        data = if ($ok -and $script:GhResult) { $script:GhResult.Data } else { $null }
    }
    if (-not $ok) {
        $payload.error = [ordered]@{
            message = if ($script:GhLastError) { [string]$script:GhLastError } else { 'Command failed.' }
            hint    = if ($script:GhLastErrorHint) { [string]$script:GhLastErrorHint } else { '' }
        }
    }
    if ($script:GhStructuredWarnings.Count -gt 0) { $payload.warnings = @($script:GhStructuredWarnings) }
    if ($script:GhStructuredDryRun.Count -gt 0) { $payload.dryRun = @($script:GhStructuredDryRun) }
    if ($script:GhResult -and $script:GhResult.Next) { $payload.suggestedNextCommand = [string]$script:GhResult.Next }
    if ($script:GhResult -and $script:GhResult.Fields.Count -gt 0) { $payload.fields = @($script:GhResult.Fields) }

    if ($script:GhStructuredOutput -eq 'json') {
        Write-Output ($payload | ConvertTo-Json -Depth 15)
    }
    else {
        Write-Output (ConvertTo-GhToon -Value $payload -Indent 0)
    }
}

function Get-GhContextToken {
    param([Parameter(Mandatory)]$Context)
    if (-not $Context.Token -or [string]::IsNullOrWhiteSpace([string]$Context.Token.Value)) {
        throw (New-ToolException -Message 'A GitHub token is required for this action.' -Hint 'Run ac to configure an account, or set GITHUB_TOKEN.')
    }
    return [string]$Context.Token.Value
}

function Get-GhRepoPrefix {
    param([Parameter(Mandatory)]$Context)
    $repository = $Context.Repository
    if (-not $repository -or -not $repository.Owner -or -not $repository.Name) {
        throw (New-ToolException -Message 'This action needs a GitHub repository remote.' -Hint 'Run it inside a repository whose origin points at github.com/OWNER/REPO.')
    }
    return "repos/$($repository.Owner)/$($repository.Name)"
}

function Get-GhRepoSlug {
    param([Parameter(Mandatory)]$Context)
    $repository = $Context.Repository
    if (-not $repository -or -not $repository.Owner -or -not $repository.Name) { return '' }
    return "$($repository.Owner)/$($repository.Name)"
}

function Get-GhWords {
    param([Parameter(Mandatory)]$Context)
    return @($Context.Options.Values | ForEach-Object { [string]$_ } | Where-Object { $_ -ne '' })
}

function Get-GhSubcommandAndRest {
    param([Parameter(Mandatory)]$Context, [string[]]$Defaults = @())
    $words = @(Get-GhWords -Context $Context)
    if ($words.Count -eq 0) { return [pscustomobject]@{ Subcommand = ''; Rest = @() } }
    return [pscustomobject]@{ Subcommand = $words[0].ToLowerInvariant(); Rest = @($words | Select-Object -Skip 1) }
}

function Require-GhWord {
    param([AllowEmptyCollection()][string[]]$Words = @(), [int]$Index = 0, [Parameter(Mandatory)][string]$Usage)
    $items = @($Words)
    if ($items.Count -le $Index -or [string]::IsNullOrWhiteSpace($items[$Index])) {
        throw (New-ToolException -Message 'Missing value.' -Hint "Usage: $Usage")
    }
    return [string]$items[$Index]
}

function Invoke-GhGet {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Endpoint,
        [Parameter(Mandatory)][string]$Operation
    )
    return Invoke-GitHubApi -Method 'Get' -Endpoint $Endpoint -Token (Get-GhContextToken -Context $Context) -Operation $Operation
}

function Write-GhRows {
    param(
        [AllowEmptyCollection()][string[]]$Headers = @(),
        [AllowEmptyCollection()][object[]]$Rows = @()
    )
    if ($script:GhStructuredOutput) { return }
    $allRows = [System.Collections.Generic.List[object]]::new()
    foreach ($row in $Rows) { $allRows.Add(@($row)) }
    $widths = @()
    for ($i = 0; $i -lt $Headers.Count; $i++) {
        $max = $Headers[$i].Length
        foreach ($row in $allRows) {
            if ($i -lt $row.Count) { $len = ([string]$row[$i]).Length; if ($len -gt $max) { $max = $len } }
        }
        $widths += [Math]::Min($max, 80)
    }
    Write-Host ''
    $headerLine = ''
    for ($i = 0; $i -lt $Headers.Count; $i++) { $headerLine += ([string]$Headers[$i]).PadRight($widths[$i] + 2) }
    Write-Host ('  ' + $headerLine) -ForegroundColor Cyan
    foreach ($row in $allRows) {
        $line = ''
        for ($i = 0; $i -lt $Headers.Count; $i++) {
            $text = if ($i -lt $row.Count) { [string]$row[$i] } else { '' }
            if ($text.Length -gt $widths[$i]) { $text = $text.Substring(0, [Math]::Max(0, $widths[$i] - 1)) + [char]0x2026 }
            $line += $text.PadRight($widths[$i] + 2)
        }
        Write-Host ('  ' + $line)
    }
    Write-Host ''
}

# --- workflow runs -----------------------------------------------------------
function ConvertTo-GhRunSummary {
    param([Parameter(Mandatory)]$Run)
    return [ordered]@{
        id         = $Run.id
        name       = [string](Get-OptionalProperty -InputObject $Run -Name 'name')
        workflow   = [string](Get-OptionalProperty -InputObject $Run -Name 'path')
        status     = [string](Get-OptionalProperty -InputObject $Run -Name 'status')
        conclusion = [string](Get-OptionalProperty -InputObject $Run -Name 'conclusion')
        branch     = [string](Get-OptionalProperty -InputObject $Run -Name 'head_branch')
        event      = [string](Get-OptionalProperty -InputObject $Run -Name 'event')
        runNumber  = Get-OptionalProperty -InputObject $Run -Name 'run_number'
        url        = [string](Get-OptionalProperty -InputObject $Run -Name 'html_url')
        createdAt  = [string](Get-OptionalProperty -InputObject $Run -Name 'created_at')
    }
}

function Invoke-PlatformRun {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $base = Get-GhRepoPrefix -Context $Context
    $parsed = Get-GhSubcommandAndRest -Context $Context
    $sub = $parsed.Subcommand
    $rest = @($parsed.Rest)
    if (-not $sub) { $sub = 'list' }

    switch ($sub) {
        'list' {
            $endpoint = "$base/actions/runs?per_page=20"
            if ($options.Branch) { $endpoint += "&branch=$([uri]::EscapeDataString([string]$options.Branch))" }
            if ($options.Ref) { $endpoint += "&branch=$([uri]::EscapeDataString([string]$options.Ref))" }
            $response = Invoke-GhGet -Context $Context -Endpoint $endpoint -Operation 'Listing workflow runs'
            $runs = @(Get-OptionalProperty -InputObject $response -Name 'workflow_runs' | Where-Object { $null -ne $_ })
            $items = @($runs | ForEach-Object { ConvertTo-GhRunSummary -Run $_ })
            $next = ''
            if ($items.Count -gt 0) { $next = "gh-tool run view $($items[0].id)" }
            Set-GhResult -Verb 'run list' -Data ([ordered]@{ count = $items.Count; runs = $items }) -Next $next -Fields @('count', 'runs[].id', 'runs[].name', 'runs[].status', 'runs[].conclusion', 'runs[].branch', 'runs[].url')
            $rows = @($items | ForEach-Object {
                    $outcome = if ($_.conclusion) { $_.conclusion } else { $_.status }
                    @($_.id, $_.name, $outcome, $_.branch, $_.createdAt)
                })
            Write-GhRows -Headers @('ID', 'WORKFLOW', 'RESULT', 'BRANCH', 'CREATED') -Rows $rows
        }
        'view' {
            $id = Require-GhWord -Words $rest -Index 0 -Usage 'run view <run-id>'
            $run = Invoke-GhGet -Context $Context -Endpoint "$base/actions/runs/$id" -Operation "Reading workflow run $id"
            $jobsResponse = Invoke-GhGet -Context $Context -Endpoint "$base/actions/runs/$id/jobs?per_page=100" -Operation "Listing jobs for run $id"
            $jobs = @(Get-OptionalProperty -InputObject $jobsResponse -Name 'jobs' | Where-Object { $null -ne $_ } |
                    ForEach-Object {
                        [ordered]@{
                            id         = $_.id
                            name       = [string]$_.name
                            status     = [string]$_.status
                            conclusion = [string]$_.conclusion
                            url        = [string](Get-OptionalProperty -InputObject $_ -Name 'html_url')
                        }
                    })
            $summary = ConvertTo-GhRunSummary -Run $run
            $summary['jobs'] = $jobs
            Set-GhResult -Verb 'run view' -Data $summary -Next "gh-tool run logs $id" -Fields @('id', 'name', 'status', 'conclusion', 'branch', 'url', 'jobs[].id', 'jobs[].name', 'jobs[].conclusion')
            $rows = @($jobs | ForEach-Object { @($_.id, $_.name, $(if ($_.conclusion) { $_.conclusion } else { $_.status })) })
            Write-GhRows -Headers @('JOB ID', 'JOB', 'RESULT') -Rows $rows
        }
        'logs' {
            $id = Require-GhWord -Words $rest -Index 0 -Usage 'run logs <run-id>'
            $endpoint = "$base/actions/runs/$id/logs"
            if ($options.DryRun) {
                Write-LogDryRun "GET $GITHUB_API_BASE_URL/$endpoint"
                Set-GhResult -Verb 'run logs' -Data ([ordered]@{ runId = $id; lines = @() }) -Next 'gh-tool run view <id>'
                return
            }
            $token = Get-GhContextToken -Context $Context
            $headers = @{
                Authorization          = "Bearer $token"
                Accept                 = 'application/vnd.github+json'
                'User-Agent'           = $USER_AGENT
                'X-GitHub-Api-Version' = $GITHUB_API_VERSION
            }
            $lines = [System.Collections.Generic.List[string]]::new()
            $response = Invoke-WebRequest -Method 'Get' -Uri "$GITHUB_API_BASE_URL/$endpoint" -Headers $headers -UseBasicParsing -MaximumRedirection 5 -TimeoutSec $GITHUB_API_TIMEOUT_SECONDS
            $content = $response.Content
            $isZip = $false
            $tempZip = $null
            if ($content -is [byte[]]) {
                if ($content.Length -ge 2 -and $content[0] -eq 0x50 -and $content[1] -eq 0x4B) { $isZip = $true }
            }
            elseif ($content -is [string] -and $content.Length -ge 2 -and $content[0] -eq [char]0x50 -and $content[1] -eq [char]0x4B) { $isZip = $true }
            if ($isZip) {
                $tempZip = Join-Path ([System.IO.Path]::GetTempPath()) ("gh-tool-run-$id-" + [guid]::NewGuid().ToString('N') + '.zip')
                $bytes = if ($content -is [byte[]]) { $content } else { [System.Text.Encoding]::GetEncoding(28591).GetBytes([string]$content) }
                [System.IO.File]::WriteAllBytes($tempZip, $bytes)
                $extract = [System.IO.Path]::ChangeExtension($tempZip, $null) + '-x'
                try {
                    Expand-Archive -LiteralPath $tempZip -DestinationPath $extract -Force
                    foreach ($file in @(Get-ChildItem -LiteralPath $extract -Recurse -File | Sort-Object FullName)) {
                        $lines.Add("==> $($file.Name) <==")
                        foreach ($line in [System.IO.File]::ReadAllLines($file.FullName)) { $lines.Add($line) }
                    }
                }
                finally {
                    Remove-Item -LiteralPath $tempZip -Force -ErrorAction SilentlyContinue
                    if (Test-Path -LiteralPath $extract) { Remove-Item -LiteralPath $extract -Recurse -Force -ErrorAction SilentlyContinue }
                }
            }
            else {
                foreach ($line in (([string]$content) -split "`r?`n")) { $lines.Add($line) }
            }
            Set-GhResult -Verb 'run logs' -Data ([ordered]@{ runId = $id; lines = @($lines) }) -Next "gh-tool run view $id" -Fields @('runId', 'lines[]')
            if (-not $script:GhStructuredOutput) {
                foreach ($line in $lines) { Write-Host $line }
            }
        }
        'dispatch' {
            $workflow = Require-GhWord -Words $rest -Index 0 -Usage 'run dispatch <workflow-file-or-id> [--ref main] [--inputs key=value]'
            $ref = if ($options.Ref) { [string]$options.Ref } else { [string]$Context.Repository.DefaultBranch }
            if (-not $ref) { $ref = $FALLBACK_DEFAULT_BRANCH }
            $body = [ordered]@{ ref = $ref }
            if (@($options.Inputs).Count -gt 0) {
                $inputs = [ordered]@{}
                foreach ($pair in @($options.Inputs)) {
                    $text = [string]$pair
                    $eq = $text.IndexOf('=')
                    if ($eq -le 0) { throw (New-ToolException -Message "Invalid --inputs value '$text'." -Hint 'Use key=value pairs, for example --inputs environment=staging') }
                    $inputs[$text.Substring(0, $eq)] = $text.Substring($eq + 1)
                }
                $body['inputs'] = $inputs
            }
            $endpoint = "$base/actions/workflows/$([uri]::EscapeDataString($workflow))/dispatches"
            Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $body -Operation "Dispatching workflow $workflow" | Out-Null
            $detail = "workflow $workflow on $ref"
            Set-GhResult -Verb 'run dispatch' -Data ([ordered]@{ dispatched = (-not $options.DryRun); workflow = $workflow; ref = $ref; inputs = if ($body.Contains('inputs')) { $body['inputs'] } else { [ordered]@{} } }) -Next 'gh-tool run list'
            Write-StepResult -Report $Context.Report -Name 'Dispatch workflow' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail $detail
        }
        'cancel' {
            $id = Require-GhWord -Words $rest -Index 0 -Usage 'run cancel <run-id>'
            $endpoint = "$base/actions/runs/$id/cancel"
            Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{} -Operation "Cancelling run $id" | Out-Null
            Set-GhResult -Verb 'run cancel' -Data ([ordered]@{ runId = $id; cancelled = (-not $options.DryRun) }) -Next "gh-tool run view $id"
            Write-StepResult -Report $Context.Report -Name 'Cancel run' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail "run $id"
        }
        'rerun' {
            $id = Require-GhWord -Words $rest -Index 0 -Usage 'run rerun <run-id>'
            $suffix = if ($options.Force) { 'rerun-failed-jobs' } else { 'rerun' }
            $endpoint = "$base/actions/runs/$id/$suffix"
            Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{} -Operation "Re-running run $id" | Out-Null
            Set-GhResult -Verb 'run rerun' -Data ([ordered]@{ runId = $id; mode = $suffix; rerun = (-not $options.DryRun) }) -Next "gh-tool run watch $id"
            Write-StepResult -Report $Context.Report -Name 'Re-run workflow' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail "run $id"
        }
        'watch' {
            $id = Require-GhWord -Words $rest -Index 0 -Usage 'run watch <run-id> [--timeout 900]'
            Invoke-GhWatchRun -Context $Context -RunId $id
        }
        default {
            throw (New-ToolException -Message "Unknown run subcommand '$sub'." -Hint 'Use: run list | view <id> | logs <id> | dispatch <workflow> | cancel <id> | rerun <id> | watch <id>')
        }
    }
}

function Invoke-GhWatchRun {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$RunId
    )
    $options = $Context.Options
    if ($options.DryRun) {
        Write-LogDryRun "poll GET $GITHUB_API_BASE_URL/$(Get-GhRepoPrefix -Context $Context)/actions/runs/$RunId every $CHECK_POLL_INTERVAL_SECONDS s for up to $($options.Timeout) s"
        Set-GhResult -Verb 'run watch' -Data ([ordered]@{ runId = $RunId; watched = $false }) -Next "gh-tool run view $RunId"
        Write-StepResult -Report $Context.Report -Name 'Watch run' -Outcome 'Planned' -Detail "would watch run $RunId"
        return
    }
    $deadline = (Get-Date).AddSeconds($options.Timeout)
    $base = Get-GhRepoPrefix -Context $Context
    while ($true) {
        $run = Invoke-GhGet -Context $Context -Endpoint "$base/actions/runs/$RunId" -Operation "Reading workflow run $RunId"
        $status = [string](Get-OptionalProperty -InputObject $run -Name 'status')
        $conclusion = [string](Get-OptionalProperty -InputObject $run -Name 'conclusion')
        Write-LogInfo "run $RunId is $status$(if ($conclusion) { " ($conclusion)" })"
        if ($status -eq 'completed') { break }
        if ((Get-Date) -ge $deadline) {
            throw (New-ToolException -Message "Run $RunId is still $status after $($options.Timeout) s." -Hint 'Re-run run watch with a larger --timeout.')
        }
        Start-Sleep -Seconds $CHECK_POLL_INTERVAL_SECONDS
    }
    $summary = ConvertTo-GhRunSummary -Run $run
    Set-GhResult -Verb 'run watch' -Data $summary -Next "gh-tool run logs $RunId"
    $outcome = if ($conclusion -in @('success', 'neutral', 'skipped')) { 'Success' } else { 'Skipped' }
    Write-StepResult -Report $Context.Report -Name 'Watch run' -Outcome $outcome -Detail "run $RunId $status$(if ($conclusion) { " ($conclusion)" })"
    if ($conclusion -and $conclusion -notin @('success', 'neutral', 'skipped')) {
        throw (New-ToolException -Message "Run $RunId finished with conclusion '$conclusion'." -Hint "Inspect the failure logs: gh-tool run logs $RunId")
    }
}

# --- checks ------------------------------------------------------------------
function Get-GhHeadShaForRef {
    param([Parameter(Mandatory)]$Context, [string]$Ref = '')
    $target = if ($Ref) { $Ref } else { 'HEAD' }
    $sha = Get-GitOutputOrNull -Arguments @('rev-parse', "$target^{commit}")
    if (-not $sha) {
        throw (New-ToolException -Message "Could not resolve '$target' to a commit." -Hint 'Pass a branch, tag, or commit SHA.')
    }
    return [string]$sha
}

function Show-GhChecksForSha {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Sha,
        [string]$Label = '',
        [switch]$Watch
    )
    $options = $Context.Options
    $stepName = 'Checks'
    if ($options.DryRun) {
        Write-LogDryRun "GET $GITHUB_API_BASE_URL/$(Get-GhRepoPrefix -Context $Context)/commits/$Sha/check-runs and /status"
        Set-GhResult -Verb 'checks' -Data ([ordered]@{ sha = $Sha; total = 0; passed = 0; pending = 0; failed = 0; checks = @() }) -Next 'gh-tool checks --watch'
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Planned' -Detail "would read checks for $Sha"
        return
    }
    $deadline = if ($Watch) { (Get-Date).AddSeconds($options.Timeout) } else { (Get-Date) }
    while ($true) {
        $rollup = Get-PullRequestCheckRollup -Context $Context -Sha $Sha
        if (-not $Watch -or $rollup.Pending -eq 0 -or $rollup.Failed -gt 0) { break }
        if ((Get-Date) -ge $deadline) {
            throw (New-ToolException -Message "Checks for $Sha still have $($rollup.Pending) running after $($options.Timeout) s." -Hint 'Re-run with a larger --timeout.')
        }
        Write-LogInfo "$($rollup.Passed)/$($rollup.Total) green, $($rollup.Pending) running, $($rollup.Failed) failed"
        Start-Sleep -Seconds $CHECK_POLL_INTERVAL_SECONDS
    }
    $items = @($rollup.Checks | ForEach-Object { [ordered]@{ name = [string]$_.Name; state = [string]$_.State } })
    $data = [ordered]@{
        sha     = $Sha
        label   = $Label
        total   = $rollup.Total
        passed  = $rollup.Passed
        pending = $rollup.Pending
        failed  = $rollup.Failed
        checks  = $items
    }
    $next = if ($rollup.Failed -gt 0) { 'gh-tool run list' } elseif ($Watch) { 'gh-tool pr --checks' } else { 'gh-tool pr --watch' }
    Set-GhResult -Verb 'checks' -Data $data -Next $next -Fields @('sha', 'total', 'passed', 'pending', 'failed', 'checks[].name', 'checks[].state')

    if (-not $script:GhStructuredOutput) {
        Write-Host ''
        Write-SectionTitle $(if ($Label) { "Checks $Label" } else { "Checks $Sha" })
        if ($rollup.Total -eq 0) { Write-TreeLine -Text 'no checks reported for this commit' -IsLast $true -Color DarkGray }
        else {
            foreach ($check in $rollup.Checks) {
                $color = switch ($check.State) {
                    'Success' { 'Green' }
                    'Pending' { 'Yellow' }
                    'Neutral' { 'DarkGray' }
                    'Skipped' { 'DarkGray' }
                    default { 'Red' }
                }
                Write-Host ($TREE_INDENT + '  ' + ('{0,-9}{1}' -f ([string]$check.State).ToLowerInvariant(), $check.Name)) -ForegroundColor $color
            }
        }
    }
    $outcome = if ($rollup.Failed -gt 0) { 'Skipped' } else { 'Success' }
    Write-StepResult -Report $Context.Report -Name $stepName -Outcome $outcome -Detail "$($rollup.Passed)/$($rollup.Total) green, $($rollup.Pending) running, $($rollup.Failed) failed"
    if ($Watch -and $rollup.Failed -gt 0) {
        $names = @($rollup.Checks | Where-Object { $_.State -eq 'Failed' } | ForEach-Object { $_.Name })
        throw (New-ToolException -Message "Checks for $Sha have $($rollup.Failed) failure(s): $($names -join ', ')." -Hint 'Fix the failures, push, then run checks again. Run "gh-tool run list" for workflow logs.')
    }
}

function Show-PullRequestChecks {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.DryRun) {
        $label = if ($Context.Options.PrNumber -gt 0) { "#$($Context.Options.PrNumber)" } else { "'$($Context.TargetBranch)'" }
        Write-LogDryRun "GET $GITHUB_API_BASE_URL/$(Get-GhRepoPrefix -Context $Context)/pulls (find $label) then commit check-runs and status"
        Set-GhResult -Verb 'pr checks' -Data ([ordered]@{ pr = $(if ($Context.Options.PrNumber -gt 0) { $Context.Options.PrNumber } else { $null }); total = 0; passed = 0; pending = 0; failed = 0; checks = @() }) -Next 'gh-tool pr --watch'
        Write-StepResult -Report $Context.Report -Name 'Checks' -Outcome 'Planned' -Detail "would read checks for $label"
        return
    }
    $number = Resolve-PullRequestNumber -Context $Context
    $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
    $sha = [string]$pullRequest.head.sha
    Show-GhChecksForSha -Context $Context -Sha $sha -Label "#$number" -Watch:$Context.Options.Watch
}

function Invoke-PlatformChecks {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $words = @(Get-GhWords -Context $Context)
    $base = Get-GhRepoPrefix -Context $Context
    $sha = ''
    $label = ''
    $watch = [bool]$options.Watch

    if ($options.DryRun) {
        $target = if ($words.Count -gt 0) { (@($words) -join ' ') } elseif ($options.Ref) { [string]$options.Ref } else { [string]$Context.TargetBranch }
        $target = if ($target) { $target } else { 'HEAD' }
        $sha = if ($target -match '^[0-9a-fA-F]{7,40}$') { $target } else { "<sha-for-$target>" }
        Show-GhChecksForSha -Context $Context -Sha $sha -Label $target -Watch:$watch
        return
    }
    if ($words.Count -gt 0) {
        $first = $words[0].ToLowerInvariant()
        if ($first -eq 'commit') {
            $ref = if (@($words).Count -gt 1) { [string]$words[1] } else { 'HEAD' }
            $sha = Get-GhHeadShaForRef -Context $Context -Ref $ref
            $label = $ref
        }
        elseif ($first -eq 'pr') {
            $number = if (@($words).Count -gt 1) { [int]$words[1] } else { Resolve-PullRequestNumber -Context $Context }
            $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
            $sha = [string]$pullRequest.head.sha
            $label = "#$number"
        }
        elseif ($first -match '^\d+$') {
            $number = [int]$first
            $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
            $sha = [string]$pullRequest.head.sha
            $label = "#$number"
        }
        elseif ($first -match '^[0-9a-fA-F]{7,40}$') {
            $sha = $first
            $label = $first.Substring(0, [Math]::Min(7, $first.Length))
        }
        else {
            $sha = Get-GhHeadShaForRef -Context $Context -Ref $first
            $label = $first
        }
    }
    elseif ($options.Ref) {
        $sha = Get-GhHeadShaForRef -Context $Context -Ref ([string]$options.Ref)
        $label = [string]$options.Ref
    }
    else {
        $branch = $Context.TargetBranch
        $number = 0
        if ($branch) { $number = Find-PullRequestByBranch -Context $Context -Branch $branch }
        if ($number -gt 0) {
            $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
            $sha = [string]$pullRequest.head.sha
            $label = "#$number"
        }
        else {
            $sha = Get-GhHeadShaForRef -Context $Context -Ref 'HEAD'
            $label = $Context.TargetBranch
        }
    }
    Show-GhChecksForSha -Context $Context -Sha $sha -Label $label -Watch:$watch
}

# --- releases ----------------------------------------------------------------
function ConvertTo-GhReleaseSummary {
    param([Parameter(Mandatory)]$Release)
    return [ordered]@{
        id          = $Release.id
        tag         = [string](Get-OptionalProperty -InputObject $Release -Name 'tag_name')
        name        = [string](Get-OptionalProperty -InputObject $Release -Name 'name')
        draft       = [bool](Get-OptionalProperty -InputObject $Release -Name 'draft')
        prerelease  = [bool](Get-OptionalProperty -InputObject $Release -Name 'prerelease')
        publishedAt = [string](Get-OptionalProperty -InputObject $Release -Name 'published_at')
        url         = [string](Get-OptionalProperty -InputObject $Release -Name 'html_url')
    }
}

function Find-GhReleaseByTag {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Base, [Parameter(Mandatory)][string]$Tag)
    try {
        return Invoke-GhGet -Context $Context -Endpoint "$base/releases/tags/$([uri]::EscapeDataString($Tag))" -Operation "Reading release $Tag"
    }
    catch {
        return $null
    }
}

function Invoke-PlatformRelease {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $base = Get-GhRepoPrefix -Context $Context
    $parsed = Get-GhSubcommandAndRest -Context $Context
    $sub = $parsed.Subcommand
    $rest = @($parsed.Rest)
    if (-not $sub) { $sub = 'list' }

    switch ($sub) {
        'list' {
            $response = Invoke-GhGet -Context $Context -Endpoint "$base/releases?per_page=30" -Operation 'Listing releases'
            $items = @($response | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-GhReleaseSummary -Release $_ })
            $next = if ($items.Count -gt 0) { "gh-tool release view $($items[0].tag)" } else { 'gh-tool release create v0.1.0' }
            Set-GhResult -Verb 'release list' -Data ([ordered]@{ count = $items.Count; releases = $items }) -Next $next -Fields @('count', 'releases[].tag', 'releases[].name', 'releases[].draft', 'releases[].prerelease', 'releases[].url')
            $rows = @($items | ForEach-Object { @($_.tag, $_.name, $(if ($_.draft) { 'draft' } elseif ($_.prerelease) { 'prerelease' } else { 'published' }), $_.publishedAt) })
            Write-GhRows -Headers @('TAG', 'NAME', 'STATE', 'PUBLISHED') -Rows $rows
        }
        'view' {
            $tag = Require-GhWord -Words $rest -Index 0 -Usage 'release view <tag|id>'
            if ($tag -match '^\d+$') { $release = Invoke-GhGet -Context $Context -Endpoint "$base/releases/$tag" -Operation "Reading release $tag" }
            else { $release = Invoke-GhGet -Context $Context -Endpoint "$base/releases/tags/$([uri]::EscapeDataString($tag))" -Operation "Reading release $tag" }
            $summary = ConvertTo-GhReleaseSummary -Release $release
            $summary['body'] = [string](Get-OptionalProperty -InputObject $release -Name 'body')
            Set-GhResult -Verb 'release view' -Data $summary -Next 'gh-tool release list' -Fields @('id', 'tag', 'name', 'draft', 'prerelease', 'publishedAt', 'url', 'body')
            if (-not $script:GhStructuredOutput) {
                Write-Host ''
                Write-Host ("  $($summary.tag)  $($summary.name)") -ForegroundColor Cyan
                if ($summary.body) { Write-Host $summary.body }
                Write-Host ("  $($summary.url)") -ForegroundColor DarkGray
            }
        }
        'create' {
            $tag = Require-GhWord -Words $rest -Index 0 -Usage 'release create <tag> [--title text] [--notes text] [--prerelease] [--draft]'
            if (-not $options.DryRun) {
                $existing = Find-GhReleaseByTag -Context $Context -Base $base -Tag $tag
                if ($existing) {
                    $summary = ConvertTo-GhReleaseSummary -Release $existing
                    Set-GhResult -Verb 'release create' -Data ([ordered]@{ created = $false; skipped = $true; tag = $tag; release = $summary }) -Next "gh-tool release view $tag"
                    Write-StepResult -Report $Context.Report -Name 'Create release' -Outcome 'Skipped' -Detail "release $tag already exists"
                    return
                }
            }
            $body = [ordered]@{ tag_name = $tag; name = $(if ($options.Title) { [string]$options.Title } else { $tag }) }
            if ($options.Notes) { $body['body'] = [string]$options.Notes; $body['generate_release_notes'] = $false }
            else { $body['generate_release_notes'] = $true }
            if ($options.Draft) { $body['draft'] = $true }
            if ($options.Prerelease) { $body['prerelease'] = $true }
            $release = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint "$base/releases" -Body $body -Operation "Creating release $tag"
            $summary = if ($release) { ConvertTo-GhReleaseSummary -Release $release } else { [ordered]@{ tag = $tag; name = $body['name'] } }
            Set-GhResult -Verb 'release create' -Data ([ordered]@{ created = (-not $options.DryRun); skipped = $false; tag = $tag; release = $summary }) -Next "gh-tool release view $tag" -Fields @('created', 'skipped', 'tag', 'release.url')
            if ($release -and $release.html_url) { Add-ReportLink -Report $Context.Report -Label 'Release' -Url ([string]$release.html_url) }
            Write-StepResult -Report $Context.Report -Name 'Create release' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail $tag
        }
        'delete' {
            $target = Require-GhWord -Words $rest -Index 0 -Usage 'release delete <tag|id> --yes'
            Confirm-DestructiveAction -Options $options -Description "Delete release $target" -ConfirmationText 'yes'
            $id = $target
            if ($target -notmatch '^\d+$') {
                if ($options.DryRun) { $id = "<id-of-$target>" }
                else {
                    $existing = Find-GhReleaseByTag -Context $Context -Base $base -Tag $target
                    if (-not $existing) { throw (New-ToolException -Message "Release $target was not found." -Hint 'Run "gh-tool release list" to see release tags.') }
                    $id = [string]$existing.id
                }
            }
            Invoke-GitHubMutation -Context $Context -Method 'Delete' -Endpoint "$base/releases/$id" -Body $null -Operation "Deleting release $target" | Out-Null
            Set-GhResult -Verb 'release delete' -Data ([ordered]@{ deleted = (-not $options.DryRun); tag = $target; id = $id }) -Next 'gh-tool release list'
            Write-StepResult -Report $Context.Report -Name 'Delete release' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail $target
        }
        default {
            throw (New-ToolException -Message "Unknown release subcommand '$sub'." -Hint 'Use: release list | view <tag> | create <tag> | delete <tag>')
        }
    }
}

# --- labels ------------------------------------------------------------------
function ConvertTo-GhLabelSummary {
    param([Parameter(Mandatory)]$Label)
    return [ordered]@{
        name        = [string]$Label.name
        color       = [string](Get-OptionalProperty -InputObject $Label -Name 'color')
        description = [string](Get-OptionalProperty -InputObject $Label -Name 'description')
        url         = [string](Get-OptionalProperty -InputObject $Label -Name 'url')
    }
}

function Invoke-PlatformLabels {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $base = Get-GhRepoPrefix -Context $Context
    $parsed = Get-GhSubcommandAndRest -Context $Context
    $sub = $parsed.Subcommand
    $rest = @($parsed.Rest)
    if (-not $sub) { $sub = 'list' }

    switch ($sub) {
        'list' {
            $response = Invoke-GhGet -Context $Context -Endpoint "$base/labels?per_page=100" -Operation 'Listing labels'
            $items = @($response | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-GhLabelSummary -Label $_ })
            Set-GhResult -Verb 'labels list' -Data ([ordered]@{ count = $items.Count; labels = $items }) -Next 'gh-tool labels create bug --color d73a4a' -Fields @('count', 'labels[].name', 'labels[].color', 'labels[].description')
            $rows = @($items | ForEach-Object { @($_.name, "#$($_.color)", $_.description) })
            Write-GhRows -Headers @('NAME', 'COLOR', 'DESCRIPTION') -Rows $rows
        }
        'create' {
            $name = Require-GhWord -Words $rest -Index 0 -Usage 'labels create <name> [--color hex] [--description text]'
            if (-not $options.DryRun) {
                $existingLabels = Invoke-GhGet -Context $Context -Endpoint "$base/labels?per_page=100" -Operation 'Listing labels'
                $existing = @($existingLabels | Where-Object { $null -ne $_ -and [string]$_.name -ieq $name }) | Select-Object -First 1
                if ($existing) {
                    Set-GhResult -Verb 'labels create' -Data ([ordered]@{ created = $false; skipped = $true; label = (ConvertTo-GhLabelSummary -Label $existing) }) -Next "gh-tool labels edit $name --color $($options.Color)"
                    Write-StepResult -Report $Context.Report -Name 'Create label' -Outcome 'Skipped' -Detail "label '$name' already exists"
                    return
                }
            }
            $body = [ordered]@{ name = $name; color = $(if ($options.Color) { ([string]$options.Color).TrimStart('#') } else { 'ededed' }) }
            if ($options.Description) { $body['description'] = [string]$options.Description }
            $created = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint "$base/labels" -Body $body -Operation "Creating label '$name'"
            Set-GhResult -Verb 'labels create' -Data ([ordered]@{ created = (-not $options.DryRun); skipped = $false; label = $(if ($created) { ConvertTo-GhLabelSummary -Label $created } else { $body }) }) -Next "gh-tool labels list"
            Write-StepResult -Report $Context.Report -Name 'Create label' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail $name
        }
        'edit' {
            $name = Require-GhWord -Words $rest -Index 0 -Usage 'labels edit <name> [--new-name text] [--color hex] [--description text]'
            $body = [ordered]@{}
            if ($options.NewName) { $body['new_name'] = [string]$options.NewName }
            if ($options.Color) { $body['color'] = ([string]$options.Color).TrimStart('#') }
            if ($options.Description) { $body['description'] = [string]$options.Description }
            if ($body.Count -eq 0) { throw (New-ToolException -Message 'Nothing to change.' -Hint 'Pass --new-name, --color, or --description.') }
            $updated = Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint "$base/labels/$([uri]::EscapeDataString($name))" -Body $body -Operation "Updating label '$name'"
            $newName = if ($options.NewName) { [string]$options.NewName } else { $name }
            Set-GhResult -Verb 'labels edit' -Data ([ordered]@{ updated = (-not $options.DryRun); name = $newName; label = $(if ($updated) { ConvertTo-GhLabelSummary -Label $updated } else { $body }) }) -Next 'gh-tool labels list'
            Write-StepResult -Report $Context.Report -Name 'Update label' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail $name
        }
        'delete' {
            $name = Require-GhWord -Words $rest -Index 0 -Usage 'labels delete <name> --yes'
            Confirm-DestructiveAction -Options $options -Description "Delete label '$name'" -ConfirmationText 'yes'
            Invoke-GitHubMutation -Context $Context -Method 'Delete' -Endpoint "$base/labels/$([uri]::EscapeDataString($name))" -Body $null -Operation "Deleting label '$name'" | Out-Null
            Set-GhResult -Verb 'labels delete' -Data ([ordered]@{ deleted = (-not $options.DryRun); name = $name }) -Next 'gh-tool labels list'
            Write-StepResult -Report $Context.Report -Name 'Delete label' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail $name
        }
        default {
            throw (New-ToolException -Message "Unknown labels subcommand '$sub'." -Hint 'Use: labels list | create <name> | edit <name> | delete <name>')
        }
    }
}

# --- milestones --------------------------------------------------------------
function ConvertTo-GhMilestoneSummary {
    param([Parameter(Mandatory)]$Milestone)
    return [ordered]@{
        number      = $Milestone.number
        title       = [string](Get-OptionalProperty -InputObject $Milestone -Name 'title')
        state       = [string](Get-OptionalProperty -InputObject $Milestone -Name 'state')
        description = [string](Get-OptionalProperty -InputObject $Milestone -Name 'description')
        dueOn       = [string](Get-OptionalProperty -InputObject $Milestone -Name 'due_on')
        openIssues  = Get-OptionalProperty -InputObject $Milestone -Name 'open_issues'
        closedIssues = Get-OptionalProperty -InputObject $Milestone -Name 'closed_issues'
        url         = [string](Get-OptionalProperty -InputObject $Milestone -Name 'html_url')
    }
}

function ConvertTo-GhDueOn {
    param([string]$Value)
    if (-not $Value) { return $null }
    if ($Value -match '^\d{4}-\d{2}-\d{2}$') { return "${Value}T00:00:00Z" }
    return $Value
}

function Invoke-PlatformMilestones {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $base = Get-GhRepoPrefix -Context $Context
    $parsed = Get-GhSubcommandAndRest -Context $Context
    $sub = $parsed.Subcommand
    $rest = @($parsed.Rest)
    if (-not $sub) { $sub = 'list' }

    switch ($sub) {
        'list' {
            $state = if ($options.Method -in @('open', 'closed', 'all')) { [string]$options.Method } else { 'all' }
            $response = Invoke-GhGet -Context $Context -Endpoint "$base/milestones?state=$state&per_page=100" -Operation 'Listing milestones'
            $items = @($response | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-GhMilestoneSummary -Milestone $_ })
            Set-GhResult -Verb 'milestones list' -Data ([ordered]@{ count = $items.Count; milestones = $items }) -Next 'gh-tool milestones view 1' -Fields @('count', 'milestones[].number', 'milestones[].title', 'milestones[].state', 'milestones[].dueOn')
            $rows = @($items | ForEach-Object { @($_.number, $_.title, $_.state, $_.dueOn, "$($_.openIssues)/$([int]$_.openIssues + [int]$_.closedIssues)") })
            Write-GhRows -Headers @('NUMBER', 'TITLE', 'STATE', 'DUE', 'OPEN/ISSUES') -Rows $rows
        }
        'view' {
            $number = Require-GhWord -Words $rest -Index 0 -Usage 'milestones view <number>'
            $milestone = Invoke-GhGet -Context $Context -Endpoint "$base/milestones/$number" -Operation "Reading milestone $number"
            $summary = ConvertTo-GhMilestoneSummary -Milestone $milestone
            Set-GhResult -Verb 'milestones view' -Data $summary -Next "gh-tool issues" -Fields @('number', 'title', 'state', 'description', 'dueOn', 'openIssues', 'closedIssues', 'url')
            if (-not $script:GhStructuredOutput) {
                Write-Host ''
                Write-Host ("  #$($summary.number) $($summary.title) [$($summary.state)]") -ForegroundColor Cyan
                if ($summary.description) { Write-Host $summary.description }
                if ($summary.dueOn) { Write-Host "  due $($summary.dueOn)" -ForegroundColor DarkGray }
            }
        }
        'create' {
            $title = Require-GhWord -Words $rest -Index 0 -Usage 'milestones create <title> [--description text] [--due-on yyyy-mm-dd]'
            if (-not $options.DryRun) {
                $existingList = Invoke-GhGet -Context $Context -Endpoint "$base/milestones?state=all&per_page=100" -Operation 'Listing milestones'
                $existing = @($existingList | Where-Object { $null -ne $_ -and [string]$_.title -ieq $title }) | Select-Object -First 1
                if ($existing) {
                    Set-GhResult -Verb 'milestones create' -Data ([ordered]@{ created = $false; skipped = $true; milestone = (ConvertTo-GhMilestoneSummary -Milestone $existing) }) -Next "gh-tool milestones view $($existing.number)"
                    Write-StepResult -Report $Context.Report -Name 'Create milestone' -Outcome 'Skipped' -Detail "milestone '$title' already exists"
                    return
                }
            }
            $body = [ordered]@{ title = $title }
            if ($options.Description) { $body['description'] = [string]$options.Description }
            if ($options.DueOn) { $body['due_on'] = ConvertTo-GhDueOn -Value ([string]$options.DueOn) }
            $created = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint "$base/milestones" -Body $body -Operation "Creating milestone '$title'"
            Set-GhResult -Verb 'milestones create' -Data ([ordered]@{ created = (-not $options.DryRun); skipped = $false; milestone = $(if ($created) { ConvertTo-GhMilestoneSummary -Milestone $created } else { $body }) }) -Next 'gh-tool milestones list'
            Write-StepResult -Report $Context.Report -Name 'Create milestone' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail $title
        }
        'edit' {
            $number = Require-GhWord -Words $rest -Index 0 -Usage 'milestones edit <number> [--title text] [--description text] [--due-on date]'
            $body = [ordered]@{}
            $title = if ($options.Title) { [string]$options.Title } elseif ($options.NewName) { [string]$options.NewName } elseif (@($rest).Count -gt 1) { (@($rest | Select-Object -Skip 1) -join ' ') } else { '' }
            if ($title) { $body['title'] = $title }
            if ($options.Description) { $body['description'] = [string]$options.Description }
            if ($options.DueOn) { $body['due_on'] = ConvertTo-GhDueOn -Value ([string]$options.DueOn) }
            if ($options.Method -in @('open', 'closed')) { $body['state'] = [string]$options.Method }
            if ($body.Count -eq 0) { throw (New-ToolException -Message 'Nothing to change.' -Hint 'Pass --title, --description, or --due-on.') }
            $updated = Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint "$base/milestones/$number" -Body $body -Operation "Updating milestone $number"
            Set-GhResult -Verb 'milestones edit' -Data ([ordered]@{ updated = (-not $options.DryRun); number = [int]$number; milestone = $(if ($updated) { ConvertTo-GhMilestoneSummary -Milestone $updated } else { $body }) }) -Next 'gh-tool milestones list'
            Write-StepResult -Report $Context.Report -Name 'Update milestone' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail "#$number"
        }
        'delete' {
            $number = Require-GhWord -Words $rest -Index 0 -Usage 'milestones delete <number> --yes'
            Confirm-DestructiveAction -Options $options -Description "Delete milestone #$number" -ConfirmationText 'yes'
            Invoke-GitHubMutation -Context $Context -Method 'Delete' -Endpoint "$base/milestones/$number" -Body $null -Operation "Deleting milestone #$number" | Out-Null
            Set-GhResult -Verb 'milestones delete' -Data ([ordered]@{ deleted = (-not $options.DryRun); number = [int]$number }) -Next 'gh-tool milestones list'
            Write-StepResult -Report $Context.Report -Name 'Delete milestone' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail "#$number"
        }
        default {
            throw (New-ToolException -Message "Unknown milestones subcommand '$sub'." -Hint 'Use: milestones list | view <number> | create <title> | edit <number> | delete <number>')
        }
    }
}

# --- projects v2 (GraphQL) ---------------------------------------------------
function Invoke-GhGraphQL {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Query,
        [hashtable]$Variables = @{}
    )
    return Invoke-GitHubApi -Method 'Post' -Endpoint 'graphql' -Token (Get-GhContextToken -Context $Context) -Body @{ query = $Query; variables = $Variables } -Operation 'Running GitHub GraphQL query'
}

function Get-GhProjectOwner {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.Org) { return [string]$Context.Options.Org }
    if ($Context.Options.Owner) { return [string]$Context.Options.Owner }
    if ($Context.Repository -and $Context.Repository.Owner) { return [string]$Context.Repository.Owner }
    throw (New-ToolException -Message 'No project owner is known.' -Hint 'Pass --org <name> or --owner <login>, or run inside a repository.')
}

$GH_GRAPHQL_PROJECT_FIELDS = @'
fragment ProjectFields on ProjectV2 {
  id
  number
  title
  url
  closed
  shortDescription
}
'@

function Invoke-PlatformProjects {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $parsed = Get-GhSubcommandAndRest -Context $Context
    $sub = $parsed.Subcommand
    $rest = @($parsed.Rest)
    if (-not $sub) { $sub = 'list' }
    $owner = Get-GhProjectOwner -Context $Context

    switch ($sub) {
        'list' {
            $query = @'
query($owner: String!) {
  repositoryOwner(login: $owner) {
    login
    ... on User { projectsV2(first: 50) { nodes { id number title url closed shortDescription } } }
    ... on Organization { projectsV2(first: 50) { nodes { id number title url closed shortDescription } } }
  }
}
'@
            $response = Invoke-GhGraphQL -Context $Context -Query $query -Variables @{ owner = $owner }
            $nodes = @()
            $ownerNode = Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject $response -Name 'data') -Name 'repositoryOwner'
            if ($ownerNode) {
                $projects = Get-OptionalProperty -InputObject $ownerNode -Name 'projectsV2'
                if ($projects) { $nodes = @(Get-OptionalProperty -InputObject $projects -Name 'nodes' | Where-Object { $null -ne $_ }) }
            }
            $items = @($nodes | ForEach-Object {
                    [ordered]@{ id = [string]$_.id; number = $_.number; title = [string]$_.title; url = [string]$_.url; closed = [bool]$_.closed; description = [string](Get-OptionalProperty -InputObject $_ -Name 'shortDescription') }
                })
            $next = if ($items.Count -gt 0) { "gh-tool projects view $($items[0].number)" } else { '' }
            Set-GhResult -Verb 'projects list' -Data ([ordered]@{ owner = $owner; count = $items.Count; projects = $items }) -Next $next -Fields @('owner', 'count', 'projects[].number', 'projects[].title', 'projects[].url', 'projects[].closed')
            $rows = @($items | ForEach-Object { @($_.number, $_.title, $(if ($_.closed) { 'closed' } else { 'open' }), $_.url) })
            Write-GhRows -Headers @('NUMBER', 'TITLE', 'STATE', 'URL') -Rows $rows
        }
        'view' {
            $number = Require-GhWord -Words $rest -Index 0 -Usage 'projects view <number>'
            $query = @'
query($owner: String!, $number: Int!) {
  repositoryOwner(login: $owner) {
    ... on User { projectV2(number: $number) { id number title url closed shortDescription items(first: 100) { nodes { id type ... on Issue { number title url } ... on PullRequest { number title url } } } } }
    ... on Organization { projectV2(number: $number) { id number title url closed shortDescription items(first: 100) { nodes { id type ... on Issue { number title url } ... on PullRequest { number title url } } } } }
  }
}
'@
            $response = Invoke-GhGraphQL -Context $Context -Query $query -Variables @{ owner = $owner; number = [int]$number }
            $ownerNode = Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject $response -Name 'data') -Name 'repositoryOwner'
            $project = if ($ownerNode) { Get-OptionalProperty -InputObject $ownerNode -Name 'projectV2' } else { $null }
            if (-not $project) { throw (New-ToolException -Message "Project #$number was not found for '$owner'." -Hint 'Run "gh-tool projects list" to see project numbers.') }
            $itemNodes = @(Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject $project -Name 'items') -Name 'nodes' | Where-Object { $null -ne $_ })
            $items = @($itemNodes | ForEach-Object {
                    [ordered]@{ id = [string]$_.id; type = [string](Get-OptionalProperty -InputObject $_ -Name 'type'); number = Get-OptionalProperty -InputObject $_ -Name 'number'; title = [string](Get-OptionalProperty -InputObject $_ -Name 'title'); url = [string](Get-OptionalProperty -InputObject $_ -Name 'url') }
                })
            $data = [ordered]@{ id = [string]$project.id; number = $project.number; title = [string]$project.title; url = [string]$project.url; closed = [bool]$project.closed; description = [string](Get-OptionalProperty -InputObject $project -Name 'shortDescription'); items = $items }
            Set-GhResult -Verb 'projects view' -Data $data -Next "gh-tool projects add $number <item-url>" -Fields @('id', 'number', 'title', 'url', 'closed', 'items[].id', 'items[].type', 'items[].number', 'items[].title')
            $rows = @($items | ForEach-Object { @($_.type, $_.number, $_.title, $_.id) })
            Write-GhRows -Headers @('TYPE', 'NUMBER', 'TITLE', 'ITEM ID') -Rows $rows
        }
        'add' {
            $number = Require-GhWord -Words $rest -Index 0 -Usage 'projects add <project-number> <issue-or-pr-url-or-number>'
            $target = Require-GhWord -Words $rest -Index 1 -Usage 'projects add <project-number> <issue-or-pr-url-or-number>'
            $mutation = 'mutation($projectId: ID!, $contentId: ID!) { addProjectV2ItemById(input: { projectId: $projectId, contentId: $contentId }) { item { id } } }'
            if ($options.DryRun) {
                Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'graphql' -Body @{ query = $mutation; variables = @{ projectId = "project-$number"; contentId = $target } } -Operation 'Adding item to project' | Out-Null
                Set-GhResult -Verb 'projects add' -Data ([ordered]@{ added = $false; project = [int]$number; item = $target }) -Next "gh-tool projects view $number"
                Write-StepResult -Report $Context.Report -Name 'Add project item' -Outcome 'Planned' -Detail "$target -> project #$number"
                return
            }
            $projectQuery = 'query($owner: String!, $number: Int!) { repositoryOwner(login: $owner) { ... on User { projectV2(number: $number) { id } } ... on Organization { projectV2(number: $number) { id } } } }'
            $projectResponse = Invoke-GhGraphQL -Context $Context -Query $projectQuery -Variables @{ owner = $owner; number = [int]$number }
            $ownerNode = Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject $projectResponse -Name 'data') -Name 'repositoryOwner'
            $projectNode = if ($ownerNode) { Get-OptionalProperty -InputObject $ownerNode -Name 'projectV2' } else { $null }
            if (-not $projectNode) { throw (New-ToolException -Message "Project #$number was not found for '$owner'." -Hint 'Run "gh-tool projects list".') }
            $contentId = $target
            if ($target -match '^\d+$') {
                $slug = Get-GhRepoSlug -Context $Context
                if (-not $slug) { throw (New-ToolException -Message 'An issue number needs a repository.' -Hint 'Pass the full issue URL instead.') }
                $parts = $slug -split '/'
                $issueQuery = 'query($owner: String!, $name: String!, $number: Int!) { repository(owner: $owner, name: $name) { issue(number: $number) { id } } }'
                $issueResponse = Invoke-GhGraphQL -Context $Context -Query $issueQuery -Variables @{ owner = $parts[0]; name = $parts[1]; number = [int]$target }
                $contentId = [string](Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject $issueResponse -Name 'data') -Name 'repository') -Name 'issue') -Name 'id')
            }
            elseif ($target -match '^https?://') {
                $resourceQuery = 'query($url: URI!) { resource(url: $url) { ... on Issue { id } ... on PullRequest { id } } }'
                $resourceResponse = Invoke-GhGraphQL -Context $Context -Query $resourceQuery -Variables @{ url = $target }
                $contentId = [string](Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject $resourceResponse -Name 'data') -Name 'resource') -Name 'id')
            }
            if (-not $contentId) { throw (New-ToolException -Message "Could not resolve '$target' to a project item." -Hint 'Pass an issue/PR URL, an issue number in this repository, or a node ID.') }
            $result = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'graphql' -Body @{ query = $mutation; variables = @{ projectId = [string]$projectNode.id; contentId = $contentId } } -Operation 'Adding item to project'
            $itemId = [string](Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject $result -Name 'data') -Name 'addProjectV2ItemById') -Name 'item') -Name 'id')
            Set-GhResult -Verb 'projects add' -Data ([ordered]@{ added = $true; project = [int]$number; itemId = $itemId; contentId = $contentId }) -Next "gh-tool projects view $number"
            Write-StepResult -Report $Context.Report -Name 'Add project item' -Outcome 'Success' -Detail "$contentId -> project #$number"
        }
        'remove' {
            $number = Require-GhWord -Words $rest -Index 0 -Usage 'projects remove <project-number> <item-id>'
            $itemId = Require-GhWord -Words $rest -Index 1 -Usage 'projects remove <project-number> <item-id>'
            $mutation = 'mutation($projectId: ID!, $itemId: ID!) { deleteProjectV2Item(input: { projectId: $projectId, itemId: $itemId }) { deletedItemId } }'
            Confirm-DestructiveAction -Options $options -Description "Remove item $itemId from project #$number" -ConfirmationText 'yes'
            if ($options.DryRun) {
                Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'graphql' -Body @{ query = $mutation; variables = @{ projectId = "project-$number"; itemId = $itemId } } -Operation 'Removing item from project' | Out-Null
                Set-GhResult -Verb 'projects remove' -Data ([ordered]@{ removed = $false; project = [int]$number; itemId = $itemId }) -Next "gh-tool projects view $number"
                Write-StepResult -Report $Context.Report -Name 'Remove project item' -Outcome 'Planned' -Detail "$itemId from project #$number"
                return
            }
            $projectQuery = 'query($owner: String!, $number: Int!) { repositoryOwner(login: $owner) { ... on User { projectV2(number: $number) { id } } ... on Organization { projectV2(number: $number) { id } } } }'
            $projectResponse = Invoke-GhGraphQL -Context $Context -Query $projectQuery -Variables @{ owner = $owner; number = [int]$number }
            $ownerNode = Get-OptionalProperty -InputObject (Get-OptionalProperty -InputObject $projectResponse -Name 'data') -Name 'repositoryOwner'
            $projectNode = if ($ownerNode) { Get-OptionalProperty -InputObject $ownerNode -Name 'projectV2' } else { $null }
            if (-not $projectNode) { throw (New-ToolException -Message "Project #$number was not found for '$owner'." -Hint 'Run "gh-tool projects list".') }
            Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'graphql' -Body @{ query = $mutation; variables = @{ projectId = [string]$projectNode.id; itemId = $itemId } } -Operation 'Removing item from project' | Out-Null
            Set-GhResult -Verb 'projects remove' -Data ([ordered]@{ removed = $true; project = [int]$number; itemId = $itemId }) -Next "gh-tool projects view $number"
            Write-StepResult -Report $Context.Report -Name 'Remove project item' -Outcome 'Success' -Detail "$itemId from project #$number"
        }
        default {
            throw (New-ToolException -Message "Unknown projects subcommand '$sub'." -Hint 'Use: projects list | view <number> | add <number> <item> | remove <number> <item-id>')
        }
    }
}

# --- secrets and variables ---------------------------------------------------
function Get-GhActionsPrefix {
    param([Parameter(Mandatory)]$Context, [string]$Kind = 'secrets')
    if ($Context.Options.Org) { return "orgs/$($Context.Options.Org)/actions" }
    return "$(Get-GhRepoPrefix -Context $Context)/actions"
}

function Get-GhSecretScopeLabel {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.Org) { return "org $($Context.Options.Org)" }
    return (Get-GhRepoSlug -Context $Context)
}

function Invoke-PlatformSecrets {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $parsed = Get-GhSubcommandAndRest -Context $Context
    $sub = $parsed.Subcommand
    $rest = @($parsed.Rest)
    if (-not $sub) { $sub = 'list' }
    $prefix = Get-GhActionsPrefix -Context $Context
    $scope = Get-GhSecretScopeLabel -Context $Context

    switch ($sub) {
        'list' {
            $response = Invoke-GhGet -Context $Context -Endpoint "$prefix/secrets?per_page=100" -Operation 'Listing secrets'
            $items = @(Get-OptionalProperty -InputObject $response -Name 'secrets' | Where-Object { $null -ne $_ } | ForEach-Object {
                    [ordered]@{ name = [string]$_.name; createdAt = [string](Get-OptionalProperty -InputObject $_ -Name 'created_at'); updatedAt = [string](Get-OptionalProperty -InputObject $_ -Name 'updated_at') }
                })
            Set-GhResult -Verb 'secrets list' -Data ([ordered]@{ scope = $scope; count = $items.Count; secrets = $items }) -Next 'gh-tool secrets set NAME --value VALUE' -Fields @('scope', 'count', 'secrets[].name', 'secrets[].updatedAt')
            $rows = @($items | ForEach-Object { @($_.name, $_.updatedAt) })
            Write-GhRows -Headers @('NAME', 'UPDATED') -Rows $rows
        }
        'set' {
            $name = Require-GhWord -Words $rest -Index 0 -Usage 'secrets set <NAME> --value <value>'
            if ($name -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') { throw (New-ToolException -Message "'$name' is not a valid secret name." -Hint 'Use letters, digits, and underscores; start with a letter or underscore.') }
            $value = if (-not [string]::IsNullOrEmpty([string]$options.Value)) { [string]$options.Value } else { [string][Environment]::GetEnvironmentVariable($name) }
            $targetArgs = if ($options.Org) { @('--org', [string]$options.Org) } else { @('--repo', (Get-GhRepoSlug -Context $Context)) }
            if ($options.DryRun) {
                Write-LogDryRun ("gh secret set {0} {1}" -f $name, ($targetArgs -join ' '))
                Set-GhResult -Verb 'secrets set' -Data ([ordered]@{ set = $false; name = $name; scope = $scope }) -Next 'gh-tool secrets list'
                Write-StepResult -Report $Context.Report -Name 'Set secret' -Outcome 'Planned' -Detail "$name in $scope"
                return
            }
            if ([string]::IsNullOrEmpty($value)) {
                throw (New-ToolException -Message "No value was given for secret '$name'." -Hint 'Pass --value <value> or set an environment variable with the same name.')
            }
            if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
                throw (New-ToolException -Message 'Setting an Actions secret needs the GitHub CLI (gh) to encrypt the value.' -Hint 'Install gh from https://cli.github.com, or set the secret in the GitHub web UI.')
            }
            $previousGhToken = $env:GH_TOKEN
            try {
                $env:GH_TOKEN = Get-GhContextToken -Context $Context
                $ghArgs = @('secret', 'set', $name) + $targetArgs
                $output = $value | & gh @ghArgs 2>&1
                if ($LASTEXITCODE -ne 0) { throw (New-ToolException -Message "gh secret set failed: $($output -join ' ')" -Hint 'Check that the token can manage Actions secrets for this scope.') }
            }
            finally { $env:GH_TOKEN = $previousGhToken }
            Set-GhResult -Verb 'secrets set' -Data ([ordered]@{ set = $true; name = $name; scope = $scope }) -Next 'gh-tool secrets list'
            Write-StepResult -Report $Context.Report -Name 'Set secret' -Outcome 'Success' -Detail "$name in $scope"
        }
        'delete' {
            $name = Require-GhWord -Words $rest -Index 0 -Usage 'secrets delete <NAME> --yes'
            Confirm-DestructiveAction -Options $options -Description "Delete secret '$name' in $scope" -ConfirmationText 'yes'
            Invoke-GitHubMutation -Context $Context -Method 'Delete' -Endpoint "$prefix/secrets/$name" -Body $null -Operation "Deleting secret '$name'" | Out-Null
            Set-GhResult -Verb 'secrets delete' -Data ([ordered]@{ deleted = (-not $options.DryRun); name = $name; scope = $scope }) -Next 'gh-tool secrets list'
            Write-StepResult -Report $Context.Report -Name 'Delete secret' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail "$name in $scope"
        }
        default {
            throw (New-ToolException -Message "Unknown secrets subcommand '$sub'." -Hint 'Use: secrets list | set <NAME> --value <value> | delete <NAME> --yes')
        }
    }
}

function Invoke-PlatformVars {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $parsed = Get-GhSubcommandAndRest -Context $Context
    $sub = $parsed.Subcommand
    $rest = @($parsed.Rest)
    if (-not $sub) { $sub = 'list' }
    $prefix = Get-GhActionsPrefix -Context $Context
    $scope = Get-GhSecretScopeLabel -Context $Context

    switch ($sub) {
        'list' {
            $response = Invoke-GhGet -Context $Context -Endpoint "$prefix/variables?per_page=100" -Operation 'Listing variables'
            $items = @(Get-OptionalProperty -InputObject $response -Name 'variables' | Where-Object { $null -ne $_ } | ForEach-Object {
                    [ordered]@{ name = [string]$_.name; value = [string](Get-OptionalProperty -InputObject $_ -Name 'value'); updatedAt = [string](Get-OptionalProperty -InputObject $_ -Name 'updated_at') }
                })
            Set-GhResult -Verb 'vars list' -Data ([ordered]@{ scope = $scope; count = $items.Count; variables = $items }) -Next 'gh-tool vars view NAME' -Fields @('scope', 'count', 'variables[].name', 'variables[].value', 'variables[].updatedAt')
            $rows = @($items | ForEach-Object { @($_.name, $_.value, $_.updatedAt) })
            Write-GhRows -Headers @('NAME', 'VALUE', 'UPDATED') -Rows $rows
        }
        'view' {
            $name = Require-GhWord -Words $rest -Index 0 -Usage 'vars view <NAME>'
            $variable = Invoke-GhGet -Context $Context -Endpoint "$prefix/variables/$name" -Operation "Reading variable '$name'"
            $data = [ordered]@{ name = [string]$variable.name; value = [string](Get-OptionalProperty -InputObject $variable -Name 'value'); updatedAt = [string](Get-OptionalProperty -InputObject $variable -Name 'updated_at') }
            Set-GhResult -Verb 'vars view' -Data $data -Next "gh-tool vars set $name --value VALUE" -Fields @('name', 'value', 'updatedAt')
            if (-not $script:GhStructuredOutput) { Write-Host ("  $($data.name) = $($data.value)") }
        }
        'set' {
            $name = Require-GhWord -Words $rest -Index 0 -Usage 'vars set <NAME> --value <value>'
            if ($name -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') { throw (New-ToolException -Message "'$name' is not a valid variable name." -Hint 'Use letters, digits, and underscores; start with a letter or underscore.') }
            if ($null -eq $options.Value -or [string]::IsNullOrEmpty([string]$options.Value)) { throw (New-ToolException -Message "vars set needs --value <value>." -Hint 'Usage: vars set NAME --value VALUE') }
            $value = [string]$options.Value
            $body = [ordered]@{ name = $name; value = $value }
            if ($options.DryRun) {
                Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint "$prefix/variables" -Body $body -Operation "Setting variable '$name'" | Out-Null
                Set-GhResult -Verb 'vars set' -Data ([ordered]@{ set = $false; name = $name; value = $value; scope = $scope }) -Next 'gh-tool vars list'
                Write-StepResult -Report $Context.Report -Name 'Set variable' -Outcome 'Planned' -Detail "$name in $scope"
                return
            }
            $exists = $false
            try {
                $existing = Invoke-GhGet -Context $Context -Endpoint "$prefix/variables/$name" -Operation "Checking variable '$name'"
                if ($existing) { $exists = $true }
            }
            catch { $exists = $false }
            if ($exists) {
                $body.Remove('name')
                Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint "$prefix/variables/$name" -Body $body -Operation "Updating variable '$name'" | Out-Null
            }
            else {
                Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint "$prefix/variables" -Body $body -Operation "Creating variable '$name'" | Out-Null
            }
            Set-GhResult -Verb 'vars set' -Data ([ordered]@{ set = $true; name = $name; value = $value; scope = $scope; updated = $exists }) -Next 'gh-tool vars list'
            Write-StepResult -Report $Context.Report -Name 'Set variable' -Outcome 'Success' -Detail "$name in $scope"
        }
        'delete' {
            $name = Require-GhWord -Words $rest -Index 0 -Usage 'vars delete <NAME> --yes'
            Confirm-DestructiveAction -Options $options -Description "Delete variable '$name' in $scope" -ConfirmationText 'yes'
            Invoke-GitHubMutation -Context $Context -Method 'Delete' -Endpoint "$prefix/variables/$name" -Body $null -Operation "Deleting variable '$name'" | Out-Null
            Set-GhResult -Verb 'vars delete' -Data ([ordered]@{ deleted = (-not $options.DryRun); name = $name; scope = $scope }) -Next 'gh-tool vars list'
            Write-StepResult -Report $Context.Report -Name 'Delete variable' -Outcome $(if ($options.DryRun) { 'Planned' } else { 'Success' }) -Detail "$name in $scope"
        }
        default {
            throw (New-ToolException -Message "Unknown vars subcommand '$sub'." -Hint 'Use: vars list | view <NAME> | set <NAME> --value <value> | delete <NAME> --yes')
        }
    }
}

# --- search ------------------------------------------------------------------
function Invoke-PlatformSearch {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $words = @(Get-GhWords -Context $Context)
    $known = @('repos', 'repo', 'repositories', 'code', 'issues', 'issue', 'prs', 'pr', 'pulls')
    if ($words.Count -eq 0) {
        throw (New-ToolException -Message 'search needs a query.' -Hint 'Usage: search repos|code|issues|prs <query>')
    }
    $kind = 'repos'
    $queryWords = $words
    if ($known -contains $words[0].ToLowerInvariant()) {
        $kind = $words[0].ToLowerInvariant()
        $queryWords = @($words | Select-Object -Skip 1)
    }
    $query = (@($queryWords) -join ' ').Trim()
    if (-not $query) { throw (New-ToolException -Message 'search needs a query.' -Hint "Usage: search $kind <query terms>") }
    if ($options.Org) { $query += " org:$($options.Org)" }
    elseif ($options.Owner) { $query += " user:$($options.Owner)" }
    switch ($kind) {
        { $_ -in @('repos', 'repo', 'repositories') } { $endpoint = 'search/repositories'; $type = 'repos' }
        'code' { $endpoint = 'search/code'; $type = 'code' }
        { $_ -in @('issues', 'issue') } { $query += ' is:issue'; $endpoint = 'search/issues'; $type = 'issues' }
        { $_ -in @('prs', 'pr', 'pulls') } { $query += ' is:pr'; $endpoint = 'search/issues'; $type = 'prs' }
    }
    $query = $query.Trim()
    $response = Invoke-GhGet -Context $Context -Endpoint "$endpoint`?q=$([uri]::EscapeDataString($query))&per_page=30" -Operation "Searching $type"
    $rawItems = @(Get-OptionalProperty -InputObject $response -Name 'items' | Where-Object { $null -ne $_ })
    $items = [System.Collections.Generic.List[object]]::new()
    foreach ($entry in $rawItems) {
        if ($type -eq 'repos') {
            $items.Add([ordered]@{ name = [string]$entry.full_name; description = [string](Get-OptionalProperty -InputObject $entry -Name 'description'); url = [string]$entry.html_url; stars = Get-OptionalProperty -InputObject $entry -Name 'stargazers_count'; language = [string](Get-OptionalProperty -InputObject $entry -Name 'language'); updatedAt = [string](Get-OptionalProperty -InputObject $entry -Name 'updated_at') })
        }
        elseif ($type -eq 'code') {
            $repo = Get-OptionalProperty -InputObject $entry -Name 'repository'
            $items.Add([ordered]@{ name = [string]$entry.name; path = [string]$entry.path; repository = [string](Get-OptionalProperty -InputObject $repo -Name 'full_name'); url = [string]$entry.html_url })
        }
        else {
            $repo = Get-OptionalProperty -InputObject $entry -Name 'repository_url'
            $items.Add([ordered]@{ number = $entry.number; title = [string]$entry.title; state = [string]$entry.state; repository = ([string]$repo -replace '^.*/repos/', ''); url = [string]$entry.html_url })
        }
    }
    $totalCount = Get-OptionalProperty -InputObject $response -Name 'total_count'
    if ($null -eq $totalCount) { $totalCount = $items.Count }
    Set-GhResult -Verb 'search' -Data ([ordered]@{ type = $type; query = $query; totalCount = $totalCount; count = $items.Count; items = @($items) }) -Next 'gh-tool api <endpoint>' -Fields @('type', 'query', 'totalCount', 'count', 'items[]')
    if ($type -eq 'repos') {
        $rows = @($items | ForEach-Object { @($_.name, $_.stars, $_.language, $_.description) })
        Write-GhRows -Headers @('REPOSITORY', 'STARS', 'LANGUAGE', 'DESCRIPTION') -Rows $rows
    }
    elseif ($type -eq 'code') {
        $rows = @($items | ForEach-Object { @($_.repository, $_.path) })
        Write-GhRows -Headers @('REPOSITORY', 'PATH') -Rows $rows
    }
    else {
        $rows = @($items | ForEach-Object { @($_.repository, "#$($_.number)", $_.state, $_.title) })
        Write-GhRows -Headers @('REPOSITORY', 'NUMBER', 'STATE', 'TITLE') -Rows $rows
    }
}

# --- raw API -----------------------------------------------------------------
function Invoke-PlatformApi {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $words = @(Get-GhWords -Context $Context)
    $endpoint = if ($words.Count -gt 0) { [string]$words[0] } else { '' }
    if (-not $endpoint) { throw (New-ToolException -Message 'api needs an endpoint.' -Hint 'Usage: api <endpoint> [--method GET|POST|PATCH|DELETE] [--body JSON]') }
    $endpoint = $endpoint.TrimStart('/')
    if ($endpoint -match '^https?://[^/]+/(.*)$') { $endpoint = $Matches[1] }
    $method = if ($options.Method) { ([string]$options.Method).Trim().ToUpperInvariant() } else { 'GET' }
    if ($method -notin @('GET', 'POST', 'PATCH', 'PUT', 'DELETE')) {
        throw (New-ToolException -Message "Unsupported HTTP method '$method'." -Hint 'Use GET, POST, PATCH, PUT, or DELETE.')
    }
    $parsedBody = $null
    if ($options.Body) {
        try { $parsedBody = [string]$options.Body | ConvertFrom-Json }
        catch { throw (New-ToolException -Message '--body must be valid JSON.' -Hint 'Example: --body "{\"title\":\"Hello\"}"') }
    }
    if ($method -eq 'GET' -and -not $options.Body) {
        if ($options.DryRun) {
            Write-LogDryRun "GET $GITHUB_API_BASE_URL/$endpoint"
            Set-GhResult -Verb 'api' -Data ([ordered]@{ method = 'GET'; endpoint = $endpoint; response = $null }) -Next 'gh-tool api <endpoint>' -Fields @('method', 'endpoint', 'response')
            Write-StepResult -Report $Context.Report -Name 'API request' -Outcome 'Planned' -Detail "GET $endpoint"
            return
        }
        $response = Invoke-GhGet -Context $Context -Endpoint $endpoint -Operation "GET $endpoint"
        Set-GhResult -Verb 'api' -Data ([ordered]@{ method = 'GET'; endpoint = $endpoint; response = $response }) -Next 'gh-tool api <endpoint>' -Fields @('method', 'endpoint', 'response')
        if (-not $script:GhStructuredOutput) {
            if ($null -eq $response) { Write-Host '  (empty response)' -ForegroundColor DarkGray }
            else { Write-Host (($response | ConvertTo-Json -Depth 10)) }
        }
    }
    else {
        $verbMethod = switch ($method) { 'GET' { 'Get' } 'POST' { 'Post' } 'PATCH' { 'Patch' } 'PUT' { 'Put' } 'DELETE' { 'Delete' } }
        $response = Invoke-GitHubMutation -Context $Context -Method $verbMethod -Endpoint $endpoint -Body $parsedBody -Operation "$method $endpoint"
        Set-GhResult -Verb 'api' -Data ([ordered]@{ method = $method; endpoint = $endpoint; requestBody = $parsedBody; response = $response }) -Next 'gh-tool api <endpoint>' -Fields @('method', 'endpoint', 'response')
        if (-not $script:GhStructuredOutput) {
            if ($options.DryRun) { Write-StepResult -Report $Context.Report -Name 'API request' -Outcome 'Planned' -Detail "$method $endpoint" }
            elseif ($null -eq $response) { Write-Host '  (empty response)' -ForegroundColor DarkGray }
            else { Write-Host (($response | ConvertTo-Json -Depth 10)) }
        }
    }
}

# --- registrations -----------------------------------------------------------
Register-QuickAction -Name 'run' -Handler 'Invoke-PlatformRun' -Scope 'repo' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'checks' -Handler 'Invoke-PlatformChecks' -Scope 'repo' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'release' -Handler 'Invoke-PlatformRelease' -Scope 'repo' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'labels' -Handler 'Invoke-PlatformLabels' -Scope 'repo' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'milestones' -Handler 'Invoke-PlatformMilestones' -Scope 'repo' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'projects' -Handler 'Invoke-PlatformProjects' -Scope 'repo' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'secrets' -Handler 'Invoke-PlatformSecrets' -Scope 'repo' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'vars' -Handler 'Invoke-PlatformVars' -Scope 'repo' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'search' -Handler 'Invoke-PlatformSearch' -Scope 'account' -NeedsApi $true -Quiet $true
Register-QuickAction -Name 'api' -Handler 'Invoke-PlatformApi' -Scope 'account' -NeedsApi $true -Quiet $true

Register-ShortcutEntry (New-ShortcutEntry 'run' 'Workflows and checks' 'run <list|view|logs|watch|dispatch|cancel|rerun> [args]' 'list, inspect, read logs, watch, dispatch, cancel, or re-run workflow runs' {
        param($Words)
        return (New-ActionParameters 'run' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'checks' 'Workflows and checks' 'checks [pr <n>|commit <ref>|<sha|n>] [--watch]' 'check status for a pull request, commit, or the current branch' {
        param($Words)
        return (New-ActionParameters 'checks' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'release' 'Releases' 'release <list|view|create|delete> [args]' 'list, view, create, or delete GitHub releases' {
        param($Words)
        return (New-ActionParameters 'release' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'labels' 'Repository metadata' 'labels <list|create|edit|delete> [args]' 'manage repository labels' {
        param($Words)
        return (New-ActionParameters 'labels' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'milestones' 'Repository metadata' 'milestones <list|view|create|edit|delete> [args]' 'manage repository milestones' {
        param($Words)
        return (New-ActionParameters 'milestones' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'projects' 'Repository metadata' 'projects <list|view|add|remove> [args]' 'work with GitHub Projects v2 boards and items' {
        param($Words)
        return (New-ActionParameters 'projects' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'secrets' 'Secrets and variables' 'secrets <list|set|delete> [args]' 'list names, set, or delete repository (or --org) Actions secrets' {
        param($Words)
        return (New-ActionParameters 'secrets' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'vars' 'Secrets and variables' 'vars <list|view|set|delete> [args]' 'manage repository (or --org) Actions variables' {
        param($Words)
        return (New-ActionParameters 'vars' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'search' 'Search and API' 'search <repos|code|issues|prs> <query>' 'search repositories, code, issues, or pull requests' {
        param($Words)
        return (New-ActionParameters 'search' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'api' 'Search and API' 'api <endpoint> [--method GET|POST|PATCH|DELETE] [--body JSON]' 'call any GitHub REST endpoint directly' {
        param($Words)
        return (New-ActionParameters 'api' $Words)
    })
