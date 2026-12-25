# ----------------------------------------------------------------------------
# bp: bump the version, write the changelog, commit, tag, and publish a release
# ----------------------------------------------------------------------------
$CHANGELOG_FILE_NAME = 'CHANGELOG.md'
$RELEASE_TAG_PATTERN = '^v?(?<major>\d+)\.(?<minor>\d+)\.(?<patch>\d+)$'
$CHANGELOG_SECTIONS = [ordered]@{
    feat     = 'Features'
    fix      = 'Fixes'
    perf     = 'Performance'
    refactor = 'Refactoring'
    docs     = 'Documentation'
    build    = 'Build'
    ci       = 'CI'
    test     = 'Tests'
    style    = 'Style'
    chore    = 'Maintenance'
    revert   = 'Reverts'
}

function Get-LatestReleaseTag {
    param([Parameter(Mandatory)][string]$Root)
    $tags = @((Invoke-GitCommand -Arguments @('tag', '--list', '--sort=-v:refname') -WorkingDirectory $Root).Output)
    foreach ($tag in $tags) {
        if (([string]$tag).Trim() -match $RELEASE_TAG_PATTERN) { return ([string]$tag).Trim() }
    }
    return $null
}

function Get-NextVersion {
    param(
        [AllowNull()][string]$LatestTag,
        [Parameter(Mandatory)][ValidateSet('major', 'minor', 'patch')][string]$Level
    )
    if (-not $LatestTag -or $LatestTag -notmatch $RELEASE_TAG_PATTERN) {
        return [pscustomobject]@{ Number = '0.1.0'; Tag = 'v0.1.0' }
    }
    $major = [int]$Matches['major']; $minor = [int]$Matches['minor']; $patch = [int]$Matches['patch']
    switch ($Level) {
        'major' { $major++; $minor = 0; $patch = 0 }
        'minor' { $minor++; $patch = 0 }
        'patch' { $patch++ }
    }
    $number = "$major.$minor.$patch"
    return [pscustomobject]@{ Number = $number; Tag = "v$number" }
}

function Get-CommitsSinceTag {
    param(
        [Parameter(Mandatory)][string]$Root,
        [AllowNull()][string]$LatestTag
    )
    $range = if ($LatestTag) { "$LatestTag..HEAD" } else { 'HEAD' }
    $result = Invoke-GitCommand -Arguments @('log', $range, '--no-merges', '--pretty=format:%h%x09%s') -WorkingDirectory $Root
    if ($result.ExitCode -ne 0) { return @() }
    return @($result.Output | Where-Object { $_ } | ForEach-Object {
            $parts = ([string]$_) -split "`t", 2
            [pscustomobject]@{ Hash = $parts[0]; Subject = $parts[1] }
        })
}

function ConvertTo-ChangelogSection {
    param(
        [Parameter(Mandatory)][string]$Tag,
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Commits
    )
    $groups = [ordered]@{}
    foreach ($section in $CHANGELOG_SECTIONS.Keys) { $groups[$section] = [System.Collections.Generic.List[string]]::new() }
    $groups['other'] = [System.Collections.Generic.List[string]]::new()

    foreach ($commit in $Commits) {
        $type = 'other'
        $text = [string]$commit.Subject
        if ($text -match $CONVENTIONAL_SUBJECT_PATTERN -and $groups.Contains($Matches['type'].ToLowerInvariant())) {
            $type = $Matches['type'].ToLowerInvariant()
            $scope = if ($Matches['scope']) { "**$($Matches['scope'].Trim('()'))**: " } else { '' }
            $text = $scope + $Matches['subject']
        }
        $groups[$type].Add("- $text ($($commit.Hash))")
    }

    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add("## $Tag - $((Get-Date).ToString('yyyy-MM-dd'))")
    foreach ($key in $groups.Keys) {
        if ($groups[$key].Count -eq 0) { continue }
        $title = if ($key -eq 'other') { 'Other' } else { $CHANGELOG_SECTIONS[$key] }
        $lines.Add('')
        $lines.Add("### $title")
        foreach ($line in $groups[$key]) { $lines.Add($line) }
    }
    return ($lines -join "`n")
}

function Update-ChangelogFile {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$Section
    )
    $path = Join-Path $Root $CHANGELOG_FILE_NAME
    $existing = if (Test-Path -LiteralPath $path -PathType Leaf) { [System.IO.File]::ReadAllText($path) } else { '' }
    $header = "# Changelog`n`n"
    $body = if ($existing.StartsWith('# Changelog')) { $existing.Substring('# Changelog'.Length).TrimStart("`r", "`n") } else { $existing }
    $text = $header + $Section + "`n`n" + $body
    [System.IO.File]::WriteAllText($path, $text.TrimEnd() + "`n", [System.Text.UTF8Encoding]::new($false))
}

function Update-PackageVersion {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$Version
    )
    $path = Join-Path $Root 'package.json'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
    $text = [System.IO.File]::ReadAllText($path)
    $updated = [regex]::Replace($text, '("version"\s*:\s*")[^"]*(")', { param($match) $match.Groups[1].Value + $Version + $match.Groups[2].Value }, 'None')
    if ($updated -eq $text) { return $false }
    [System.IO.File]::WriteAllText($path, $updated, [System.Text.UTF8Encoding]::new($false))
    return $true
}

function Invoke-QuickBump {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Release'
    $options = $Context.Options
    $repository = $Context.Repository
    $root = $repository.Root
    Enter-Step -Report $Context.Report -Name $stepName

    $level = ''
    $givenValues = @($options.Values | Where-Object { $_ })
    if ($givenValues.Count -gt 0) { $level = ([string]$givenValues[0]).ToLowerInvariant() }
    if (-not $level) { $level = 'patch' }
    if ($level -notin @('major', 'minor', 'patch')) {
        throw (New-ToolException -Message "'$level' is not a version level." -Hint 'Use: bp major | bp minor | bp patch')
    }
    if ($Context.TargetBranch -ne $repository.DefaultBranch) {
        throw (New-ToolException -Message "Releases are cut from '$($repository.DefaultBranch)', you are on '$($Context.TargetBranch)'." -Hint "Merge your work first, then: br $($repository.DefaultBranch)")
    }
    if (@((Invoke-GitCommand -Arguments @('status', '--porcelain') -WorkingDirectory $root).Output | Where-Object { $_ }).Count -gt 0) {
        throw (New-ToolException -Message 'The working tree has uncommitted changes.' -Hint 'Commit or stash them first (c, cm, ss), so the release commit holds only the version and changelog.')
    }

    $latestTag = Get-LatestReleaseTag -Root $root
    $next = Get-NextVersion -LatestTag $latestTag -Level $level
    $commits = @(Get-CommitsSinceTag -Root $root -LatestTag $latestTag)
    if ($commits.Count -eq 0) {
        throw (New-ToolException -Message "No commits since $latestTag, nothing to release.")
    }
    $section = ConvertTo-ChangelogSection -Tag $next.Tag -Commits $commits
    $from = if ($latestTag) { $latestTag } else { 'the first commit' }

    if ($options.DryRun) {
        Write-LogDryRun "release $($next.Tag) from $from ($($commits.Count) commit(s))"
        foreach ($line in ($section -split "`n")) { Write-LogDryRun "  $line" }
        Write-LogDryRun "write $CHANGELOG_FILE_NAME, set package.json version if present, commit 'chore(release): $($next.Tag)', push, tag, publish the release"
        Complete-Step -Context $Context -Name $stepName -Detail "$($next.Tag) planned"
        return
    }

    Update-ChangelogFile -Root $root -Section $section
    $packageChanged = Update-PackageVersion -Root $root -Version $next.Number
    $filesToStage = @($CHANGELOG_FILE_NAME)
    if ($packageChanged) { $filesToStage += 'package.json' }

    Invoke-GitMutation -Context $Context -Arguments (@('add', '--') + $filesToStage) -Operation 'Staging release files' | Out-Null
    $versionText = $next.Tag.TrimStart('v')
    $releaseMessage = "chore(release): $($next.Tag)`n`nv$versionText`n`nwhy:`n- publish the next release with generated changelog notes"
    $commitArguments = @(Get-GitIdentityArguments -Context $Context) + @('commit', '-m', $releaseMessage)
    Invoke-GitMutation -Context $Context -Arguments $commitArguments -Operation 'Committing the release' | Out-Null
    Invoke-BranchPush -Context $Context

    $options.Tag = $next.Tag
    $options.Message = "Release $($next.Tag)"
    Invoke-TagCreation -Context $Context
    Invoke-TagPush -Context $Context

    $releaseBody = @{ tag_name = $next.Tag; name = $next.Tag; body = $section; draft = $false; prerelease = $false }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/releases"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $releaseBody -Operation 'Publishing the release'
    $releaseUrl = if ($response) { [string](Get-OptionalProperty -InputObject $response -Name 'html_url') } else { '' }
    if ($releaseUrl) { Add-ReportLink -Report $Context.Report -Label 'Release' -Url $releaseUrl }
    Complete-Step -Context $Context -Name $stepName -Detail "$($next.Tag) published ($($commits.Count) commit(s))"
}
