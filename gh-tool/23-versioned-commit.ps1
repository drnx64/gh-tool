# ----------------------------------------------------------------------------
# vc: versioned commit template with automatic changelog entry
# ----------------------------------------------------------------------------
# Usage:  vc <subject> ["<section>: <item>; <section>: <item>"]
# Keep the subject short, plain, and straight to the point; it becomes the commit title.
# Put the details in the sections, which go in the body instead of the title.
# Sections: breaking, whats new, bug fixes, refactor, perf, ui, deps, why,
#           test, known issues, next. Empty sections are omitted.
# The version (vX.Y.Z[letter]) is calculated from the latest version in
# CHANGELOG.md or commit history: breaking or "major rewrite" bumps X, a
# feature or "whats new" bumps Y, hotfix/micro-fix bumps the letter suffix
# (a -> b -> ... -> z), everything else bumps Z. Everything generated is lowercase.
$VERSIONED_SECTION_ORDER = @('breaking', 'whats new', 'bug fixes', 'refactor', 'perf', 'ui', 'deps', 'why', 'test', 'known issues', 'next')
$VERSIONED_SECTION_ALIASES = @{
    'breaking'         = 'breaking'
    'breaking change'  = 'breaking'
    'breaking changes' = 'breaking'
    'whats new'        = 'whats new'
    'what''s new'      = 'whats new'
    'whats-new'        = 'whats new'
    'new'              = 'whats new'
    'feature'          = 'whats new'
    'features'         = 'whats new'
    'feat'             = 'whats new'
    'bug fix'          = 'bug fixes'
    'bug fixes'        = 'bug fixes'
    'bugfix'           = 'bug fixes'
    'bugfixes'         = 'bug fixes'
    'fix'              = 'bug fixes'
    'fixes'            = 'bug fixes'
    'hotfix'           = 'bug fixes'
    'hotfixes'         = 'bug fixes'
    'micro'            = 'bug fixes'
    'micro fix'        = 'bug fixes'
    'micro fixes'      = 'bug fixes'
    'microfix'         = 'bug fixes'
    'micro-fix'        = 'bug fixes'
    'refactor'         = 'refactor'
    'refactoring'      = 'refactor'
    'perf'             = 'perf'
    'performance'      = 'perf'
    'ui'               = 'ui'
    'style'            = 'ui'
    'styling'          = 'ui'
    'deps'             = 'deps'
    'dependencies'     = 'deps'
    'dependency'       = 'deps'
    'why'              = 'why'
    'reason'           = 'why'
    'test'             = 'test'
    'tests'            = 'test'
    'testing'          = 'test'
    'known'            = 'known issues'
    'known issue'      = 'known issues'
    'known issues'     = 'known issues'
    'next'             = 'next'
    'todo'             = 'next'
}

function Test-VersionedHotfixText {
    param([AllowEmptyString()][string]$Text = '')
    if (-not $Text) { return $false }
    if ($Text -match '(?i)(?:^|[\s;|])(?:hotfix(?:es)?|micro(?:[- ]?fix(?:es)?)?)\s*:') { return $true }
    return [bool]($Text -match '(?i)\bhotfix\b|\bmicro[- ]?fix\b|\bmicrofix\b')
}

function New-VersionedSectionTable {
    $sections = [ordered]@{}
    foreach ($name in $VERSIONED_SECTION_ORDER) {
        $sections[$name] = [System.Collections.Generic.List[string]]::new()
    }
    return $sections
}

function Get-VersionedSectionLabelPattern {
    $labels = @($VERSIONED_SECTION_ALIASES.Keys | Sort-Object Length -Descending | ForEach-Object { [regex]::Escape($_) })
    return '(?i)(?:^|[\s;|])(?<label>' + ($labels -join '|') + ')\s*:'
}

function Split-VersionedInput {
    param([Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Words)
    $raw = ((@($Words) -join ' ').Trim())
    if (-not $raw) {
        throw (New-ToolException -Message 'vc needs a subject.' -Hint 'Usage: vc <subject> ["whats new: ...; bug fixes: ..."]')
    }

    $separator = [regex]::Match($raw, '(^|\s)--(\s|$)')
    if ($separator.Success) {
        $subject = $raw.Substring(0, $separator.Index).Trim()
        $sections = $raw.Substring($separator.Index + $separator.Length).Trim()
        if (-not $subject) {
            throw (New-ToolException -Message 'vc needs a subject before the sections.' -Hint 'Usage: vc <subject> ["whats new: ...; bug fixes: ..."]')
        }
        return [pscustomobject]@{ Subject = $subject; Sections = $sections }
    }

    $labelPattern = Get-VersionedSectionLabelPattern
    foreach ($match in [regex]::Matches($raw, $labelPattern)) {
        # A conventional subject such as "feat: add x" also looks like a label at index 0.
        # Skip it and split at the next label, so the title stays short and details go in the body.
        $subject = $raw.Substring(0, $match.Index).Trim()
        if ($subject) {
            $sections = $raw.Substring($match.Index).Trim()
            return [pscustomobject]@{ Subject = $subject; Sections = $sections }
        }
    }
    return [pscustomobject]@{ Subject = $raw; Sections = '' }
}

function ConvertTo-VersionedSections {
    param([AllowEmptyString()][string]$Text = '')
    $sections = New-VersionedSectionTable
    if (-not $Text) { return $sections }

    $current = $null
    foreach ($segment in @($Text -split "[`r`n;|]+")) {
        $piece = ([string]$segment).Trim()
        if (-not $piece) { continue }

        $label = $null
        if ($piece -match "^(?<label>[A-Za-z][A-Za-z' -]*?)\s*:\s*(?<rest>.*)$") {
            $candidate = (($Matches['label'].Trim() -replace '\s+', ' ').ToLowerInvariant())
            if ($VERSIONED_SECTION_ALIASES.ContainsKey($candidate)) {
                $label = [string]$VERSIONED_SECTION_ALIASES[$candidate]
                $piece = $Matches['rest'].Trim()
            }
        }
        if ($label) { $current = $label }
        if (-not $current) { continue }

        $item = ($piece -replace '^[-*]\s*', '').Trim()
        if ($item) { [void]$sections[$current].Add($item.ToLowerInvariant()) }
    }
    return $sections
}

function Get-VersionedSectionCount {
    param([Parameter(Mandatory)]$Sections)
    $count = 0
    foreach ($name in $VERSIONED_SECTION_ORDER) { $count += $Sections[$name].Count }
    return $count
}

function Add-VersionedAutoSections {
    param(
        [Parameter(Mandatory)]$Sections,
        [Parameter(Mandatory)][string]$Type,
        [Parameter(Mandatory)][string]$Subject
    )
    if ((Get-VersionedSectionCount -Sections $Sections) -gt 0) { return }
    $target = switch ($Type) {
        'feat'     { 'whats new' }
        'fix'      { 'bug fixes' }
        'perf'     { 'perf' }
        'refactor' { 'refactor' }
        'style'    { 'ui' }
        'test'     { 'test' }
        'build'    { 'deps' }
        default    { '' }
    }
    if ($target) { [void]$Sections[$target].Add($Subject.ToLowerInvariant()) }
}

function Resolve-VersionedSubject {
    param([Parameter(Mandatory)][string]$SubjectText)
    $text = (($SubjectText.Trim() -replace '\s+', ' ').ToLowerInvariant())
    if (-not $text) {
        throw (New-ToolException -Message 'vc needs a subject.' -Hint 'Usage: vc <subject> ["whats new: ...; bug fixes: ..."]')
    }

    $hotfix = Test-VersionedHotfixText -Text $text
    if ($text -match '^(?:hotfix|micro[- ]?fix|microfix)(?<scope>\([^)]*\))?(?<breaking>!)?\s*:\s+(?<subject>\S.*)$') {
        $scope = if ($Matches['scope']) { $Matches['scope'].Trim('()').ToLowerInvariant() } else { '' }
        return [pscustomobject]@{ Type = 'fix'; Scope = $scope; Breaking = [bool]$Matches['breaking']; Subject = $Matches['subject'].Trim().ToLowerInvariant(); Hotfix = $true }
    }
    if ($text -match '^hotfix\s+(?<subject>\S.*)$') {
        return [pscustomobject]@{ Type = 'fix'; Scope = ''; Breaking = $false; Subject = $Matches['subject'].Trim().ToLowerInvariant(); Hotfix = $true }
    }

    $commitType = ''
    $scope = ''
    $breaking = $false
    $subject = $text
    if ($text -match $CONVENTIONAL_SUBJECT_PATTERN) {
        try { $commitType = Resolve-CommitType -Value $Matches['type'] } catch { $commitType = '' }
        if ($commitType) {
            if ($Matches['scope']) { $scope = $Matches['scope'].Trim('()').ToLowerInvariant() }
            $breaking = [bool]$Matches['breaking']
            $subject = $Matches['subject'].Trim().ToLowerInvariant()
        }
    }
    if (-not $commitType) {
        $inferred = Get-InferredCommitType -Message $text
        if ($inferred) {
            $commitType = $inferred
            $subject = (Remove-RedundantTypeWord -Subject $subject -Type $commitType).ToLowerInvariant()
        }
        elseif ($hotfix) { $commitType = 'fix' }
        else { $commitType = 'chore' }
    }
    return [pscustomobject]@{ Type = $commitType; Scope = $scope; Breaking = $breaking; Subject = $subject; Hotfix = $hotfix }
}

function New-SemanticVersionObject {
    param([int]$Major, [int]$Minor, [int]$Patch, [AllowEmptyString()][string]$Letter = '')
    $normalizedLetter = $Letter.Trim().ToLowerInvariant()
    $number = "$Major.$Minor.$Patch"
    $full = $number + $normalizedLetter
    return [pscustomobject]@{ Major = $Major; Minor = $Minor; Patch = $Patch; Letter = $normalizedLetter; Number = $number; Full = $full }
}

function Test-SemanticVersionGreater {
    param($Candidate, $Current)
    if ($null -eq $Current) { return $true }
    if ($Candidate.Major -ne $Current.Major) { return $Candidate.Major -gt $Current.Major }
    if ($Candidate.Minor -ne $Current.Minor) { return $Candidate.Minor -gt $Current.Minor }
    if ($Candidate.Patch -ne $Current.Patch) { return $Candidate.Patch -gt $Current.Patch }
    $candidateLetter = [string]$Candidate.Letter
    $currentLetter = [string]$Current.Letter
    if ($candidateLetter -eq $currentLetter) { return $false }
    if (-not $currentLetter) { return $true }
    if (-not $candidateLetter) { return $false }
    return [string]::CompareOrdinal($candidateLetter, $currentLetter) -gt 0
}

function Get-LatestVersionNumber {
    param([Parameter(Mandatory)][string]$Root)
    $best = $null
    $pattern = '(?i)(?<![0-9a-z])v(?<major>\d+)\.(?<minor>\d+)\.(?<patch>\d+)(?<letter>[a-z])?(?![0-9a-z])(?!-dev\b)'

    $changelogPath = Join-Path $Root $CHANGELOG_FILE_NAME
    if (Test-Path -LiteralPath $changelogPath -PathType Leaf) {
        $changelogText = [System.IO.File]::ReadAllText($changelogPath)
        foreach ($line in ($changelogText -split "`r?`n")) {
            if ($line -notmatch '^\s*##?\s*') { continue }
            $match = [regex]::Match($line, $pattern)
            if (-not $match.Success) { continue }
            $candidate = New-SemanticVersionObject -Major ([int]$match.Groups['major'].Value) -Minor ([int]$match.Groups['minor'].Value) -Patch ([int]$match.Groups['patch'].Value) -Letter ([string]$match.Groups['letter'].Value)
            if (Test-SemanticVersionGreater -Candidate $candidate -Current $best) { $best = $candidate }
        }
    }

    $log = Invoke-GitCommand -Arguments @('log', '--format=%B') -WorkingDirectory $Root
    if ($log.ExitCode -eq 0) {
        foreach ($match in [regex]::Matches(($log.Output -join "`n"), $pattern)) {
            $candidate = New-SemanticVersionObject -Major ([int]$match.Groups['major'].Value) -Minor ([int]$match.Groups['minor'].Value) -Patch ([int]$match.Groups['patch'].Value) -Letter ([string]$match.Groups['letter'].Value)
            if (Test-SemanticVersionGreater -Candidate $candidate -Current $best) { $best = $candidate }
        }
    }
    return $best
}

function Get-NextVersionedVersion {
    param(
        [AllowNull()]$Latest,
        [Parameter(Mandatory)][ValidateSet('major', 'minor', 'patch', 'hotfix')][string]$Level
    )
    if ($null -eq $Latest) {
        switch ($Level) {
            'major' { return '1.0.0' }
            'minor' { return '0.1.0' }
            'hotfix' { return '0.0.1a' }
            default { return '0.0.1' }
        }
    }
    $major = [int]$Latest.Major
    $minor = [int]$Latest.Minor
    $patch = [int]$Latest.Patch
    $letter = [string]$Latest.Letter
    switch ($Level) {
        'major' { $major++; $minor = 0; $patch = 0; $letter = '' }
        'minor' { $minor++; $patch = 0; $letter = '' }
        'patch' { $patch++; $letter = '' }
        'hotfix' {
            if (-not $letter) { $letter = 'a' }
            elseif ($letter -lt 'z') { $letter = [string][char]([int][char]$letter + 1) }
            else { $patch++; $letter = '' }
        }
    }
    return "$major.$minor.$patch$letter"
}

function Format-VersionedSectionLines {
    param([Parameter(Mandatory)]$Sections)
    $lines = [System.Collections.Generic.List[string]]::new()
    foreach ($name in $VERSIONED_SECTION_ORDER) {
        if (-not $Sections.Contains($name) -or $Sections[$name].Count -eq 0) { continue }
        if ($lines.Count -gt 0) { $lines.Add('') }
        $lines.Add("${name}:")
        foreach ($item in $Sections[$name]) { $lines.Add("- $item") }
    }
    return ($lines -join "`n")
}

function Format-VersionedCommitMessage {
    param(
        [Parameter(Mandatory)]$SubjectInfo,
        [Parameter(Mandatory)][string]$Version,
        [Parameter(Mandatory)]$Sections
    )
    $header = $SubjectInfo.Type
    if ($SubjectInfo.Scope) { $header += "($($SubjectInfo.Scope))" }
    if ($SubjectInfo.Breaking) { $header += '!' }
    $header += ": $($SubjectInfo.Subject)"
    $message = $header + "`n`nv$Version"
    $sectionText = Format-VersionedSectionLines -Sections $Sections
    if ($sectionText) { $message += "`n`n" + $sectionText }
    return $message
}

function Format-VersionedChangelogEntry {
    param(
        [Parameter(Mandatory)][string]$Version,
        [Parameter(Mandatory)][string]$Hash,
        [Parameter(Mandatory)]$Sections
    )
    $entry = "## v$Version ($Hash)"
    $sectionText = Format-VersionedSectionLines -Sections $Sections
    if ($sectionText) { $entry += "`n`n" + $sectionText }
    return $entry
}

function Update-VersionedChangelogFile {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$Section
    )
    $path = Join-Path $Root $CHANGELOG_FILE_NAME
    $existing = if (Test-Path -LiteralPath $path -PathType Leaf) { [System.IO.File]::ReadAllText($path) } else { '' }
    $body = $existing
    if ($body -match '^\s*#\s*changelog[^\r\n]*(?:\r?\n)+') {
        $body = $body.Substring($Matches[0].Length)
    }
    elseif ($body -match '^\s*#\s*changelog[^\r\n]*') {
        $body = $body.Substring($Matches[0].Length).TrimStart("`r", "`n")
    }
    $text = "# changelog`n`n" + $Section + "`n`n" + $body
    [System.IO.File]::WriteAllText($path, $text.TrimEnd() + "`n", [System.Text.UTF8Encoding]::new($false))
}

function Show-VersionedMessageBlock {
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][string]$Text
    )
    Write-Host ''
    Write-Host "  $Title" -ForegroundColor Cyan
    foreach ($line in ($Text -split "`n")) {
        if ($line) { Write-Host "    $line" } else { Write-Host '' }
    }
}

function Invoke-QuickVersionedCommit {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Versioned commit'
    $options = $Context.Options
    $root = $Context.Repository.Root
    Enter-Step -Report $Context.Report -Name $stepName

    $words = @($options.Values | Where-Object { $_ })
    if ($words.Count -eq 0) {
        throw (New-ToolException -Message 'vc needs a subject.' -Hint 'Usage: vc <subject> ["whats new: ...; bug fixes: ..."]')
    }
    $inputParts = Split-VersionedInput -Words $words
    $subjectInfo = Resolve-VersionedSubject -SubjectText $inputParts.Subject
    $sections = ConvertTo-VersionedSections -Text $inputParts.Sections
    Add-VersionedAutoSections -Sections $sections -Type $subjectInfo.Type -Subject $subjectInfo.Subject

    $status = Invoke-GitCommand -Arguments @('status', '--porcelain=v1') -WorkingDirectory $root
    $entries = @(ConvertFrom-PorcelainEntries -Lines @($status.Output))
    if ($entries.Count -eq 0) {
        throw (New-ToolException -Message 'Nothing to commit: the working tree is clean.' -Hint 'Make a change first, then run vc again.')
    }

    $featureFixCount = $sections['whats new'].Count + $sections['bug fixes'].Count
    $isBreaking = $subjectInfo.Breaking -or ($sections['breaking'].Count -gt 0) -or ($subjectInfo.Subject -match '^breaking\b|\bmajor rewrite\b') -or ($featureFixCount -gt 50)
    $isHotfix = $subjectInfo.Hotfix -or (Test-VersionedHotfixText -Text $inputParts.Sections)
    if ($isBreaking) { $level = 'major' }
    elseif ($sections['whats new'].Count -gt 0 -or $subjectInfo.Type -eq 'feat') { $level = 'minor' }
    elseif ($isHotfix) { $level = 'hotfix' }
    else { $level = 'patch' }

    $latest = Get-LatestVersionNumber -Root $root
    $version = Get-NextVersionedVersion -Latest $latest -Level $level
    $previous = if ($latest) { "v$($latest.Full)" } else { 'none' }
    $commitMessage = Format-VersionedCommitMessage -SubjectInfo $subjectInfo -Version $version -Sections $sections
    $changelogPreview = Format-VersionedChangelogEntry -Version $version -Hash '<hash>' -Sections $sections

    if ($options.DryRun) {
        Write-LogDryRun "version v$version ($level bump from $previous)"
        foreach ($line in ($commitMessage -split "`n")) { Write-LogDryRun "  $line" }
        Write-LogDryRun "prepend to ${CHANGELOG_FILE_NAME}:"
        foreach ($line in ($changelogPreview -split "`n")) { Write-LogDryRun "  $line" }
        $pushText = if ($options.NoPush) { 'no push (--no-push)' } else { "push '$($Context.TargetBranch)'" }
        Write-LogDryRun "stage all, commit, update $CHANGELOG_FILE_NAME, commit 'docs(changelog): add v$version (<hash>)', $pushText"
        Complete-Step -Context $Context -Name $stepName -Detail "v$version planned"
        return
    }

    $options.All = $true
    $options.Message = $commitMessage
    Invoke-Staging -Context $Context
    if (-not (Test-HasStagedChanges -Context $Context)) {
        throw (New-ToolException -Message 'Nothing to commit after staging.' -Hint 'Make a change first, then run vc again.')
    }
    Invoke-Commit -Context $Context
    $mainHash = [string]$Context.CommitHash
    if (-not $mainHash) {
        $mainHash = [string](Get-GitOutputOrNull -Arguments @('rev-parse', '--short', 'HEAD') -WorkingDirectory $root)
    }

    $changelogEntry = Format-VersionedChangelogEntry -Version $version -Hash $mainHash -Sections $sections
    Update-VersionedChangelogFile -Root $root -Section $changelogEntry
    Invoke-GitMutation -Context $Context -Arguments @('add', '--', $CHANGELOG_FILE_NAME) -Operation 'Staging the changelog' | Out-Null

    $options.Message = "docs(changelog): add v$version ($mainHash)"
    $options.SkipChecks = $true
    Invoke-Commit -Context $Context
    $changelogHash = [string]$Context.CommitHash

    if (-not $options.NoPush) {
        Invoke-BranchPush -Context $Context
    }

    Show-VersionedMessageBlock -Title "v$version ($level bump from $previous)" -Text $commitMessage
    Show-VersionedMessageBlock -Title "changelog v$version ($mainHash)" -Text $changelogEntry
    Write-Host ''
    Write-Host "  commit       $mainHash" -ForegroundColor Green
    Write-Host "  changelog    $changelogHash"
    Complete-Step -Context $Context -Name $stepName -Detail "v$version ($mainHash)"
}

Register-QuickAction -Name 'versioned' -Handler 'Invoke-QuickVersionedCommit' -Scope 'repo'
Register-ShortcutEntry (New-ShortcutEntry 'vc' 'Ship and commit' 'vc <subject> [section: item; ...]' 'versioned commit: short plain title, details in body sections, auto vX.Y.Z[letter], changelog with hash, push (--no-push keeps local)' {
        param($Words)
        return (New-ActionParameters 'versioned' $Words)
    })
