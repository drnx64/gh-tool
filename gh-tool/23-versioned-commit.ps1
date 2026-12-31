# ----------------------------------------------------------------------------
# vc: versioned commit template with automatic changelog entry in the same commit
# ----------------------------------------------------------------------------
# AGENTS: MANDATORY READING BEFORE SCORING OR WRITING ANY COMMIT MESSAGE.
# Every agent must read and follow these rules before scoring changes or writing
# a commit message:
#
#   Before scoring changes or writing a commit message, inspect all three:
#     git status --short
#     git diff --cached --stat
#     git diff --cached
#
#   1. Score only the staged diff. Do not estimate from memory, and do not score
#      unstaged, untracked, or already-committed work. If nothing is staged,
#      stage the intended files first (or ask the user which changes to stage).
#      Never invent files or changes.
#   2. Use only the script's own numbers. Take categories, point ranges, bump
#      thresholds, and the word-count rule (short 1-3 words = minimum, 4-7 =
#      midpoint, 8+ = maximum) from this file / gh-tool.ps1. Never invent point
#      values, ranges, or version thresholds.
#   3. Group, don't count lines. Split the staged diff into logical changes
#      (features, fixes, docs, tests), assign each to its matching section, and
#      let the grouping decide the item count.
#   4. Show the breakdown first. In plain text, list each logical change, its
#      assigned section, and the points it earns from the script's ranges, then
#      the total against the existing accumulated points derived from
#      CHANGELOG.md entries (no separate state file is used).
#   5. Never force Major. Do not bump X just because many features or high points
#      were added. Only a real break or migration in an existing API, command,
#      config, or workflow justifies breaking / Major.
#   6. Let the script roll the version. Pass the section items to vc (or c / cm /
#      sh) and let gh-tool.ps1 compute the final vX.Y.Z[a-g] bump and write
#      CHANGELOG.md (points are derived from the changelog entries).
#   7. Lowercase conditional sections only. The final message includes only the
#      relevant populated sections from whats new, bug fixes, why, test (plus
#      breaking only when rule 5 truly applies), in the canonical order.
#   8. Ask when something conflicts. If the existing accumulated points, a
#      previously assigned value, or a pre-existing category/state makes the
#      score questionable or contradictory, stop and ask the user before
#      committing.
# ----------------------------------------------------------------------------
# Usage:  vc <subject> ["<section>: <item>; <section>: <item>"]
# Keep the subject short, plain, and straight to the point; it becomes the commit title.
# Put the details in the sections, which go in the body instead of the title.
# The same sections are prepended to CHANGELOG.md before the single commit, so
# the commit holds the changes and changelog; accumulated points are derived
# from the changelog entries themselves. No separate state file is created.
# Changelog updates never add points; only the body sections do.
# Default changelog template (unless the user requests another template):
#   # **<equiv> CHANGELOG**
#   ---
#   ## [ vX.Y.Z[letter] ]
#   **<star> section**
#   - item
#   ---
# No commit hash is embedded because the changelog lives in the same commit.
# Sections: breaking, whats new, bug fixes, refactor, perf, ui, deps, why,
#           test, known issues, next. Empty sections are omitted.
# The version (vX.Y.Z[letter]) is calculated from the latest version in
# CHANGELOG.md or commit history. Every category adds points (see ranges below)
# toward a minor release threshold of 100 points. Below the threshold a release
# worth 1+ points increments the patch number Z once (never skipping Z), even for
# "whats new" items; when its point total has a fractional part, that fraction
# picks a letter from a-g (0.01-0.14=a, 0.15-0.28=b, 0.29-0.42=c, 0.43-0.56=d,
# 0.57-0.70=e, 0.71-0.85=f, 0.86-0.99=g). A fractional release under 1 point
# keeps Z and uses its band letter; repeated or colliding letters advance to the
# next letter, rolling over to the next patch after g. Explicit hotfix/micro-fix
# always uses a letter. Breaking changes bump X and drop the letter. Everything
# generated is lowercase.
$VERSIONED_SECTION_ORDER = @('breaking', 'whats new', 'bug fixes', 'refactor', 'perf', 'ui', 'deps', 'why', 'test', 'known issues', 'next')
$VERSIONED_MINOR_THRESHOLD = 100.0
$VERSIONED_LETTERS = @('a', 'b', 'c', 'd', 'e', 'f', 'g')
$VERSIONED_LETTER_BANDS = [ordered]@{
    a = @(0.01, 0.14)
    b = @(0.15, 0.28)
    c = @(0.29, 0.42)
    d = @(0.43, 0.56)
    e = @(0.57, 0.70)
    f = @(0.71, 0.85)
    g = @(0.86, 0.99)
}
$VERSIONED_POINT_RANGES = [ordered]@{
    'whats new' = @(4.0, 8.0)
    'ui'        = @(1.0, 3.0)
    'perf'      = @(1.0, 3.0)
    'refactor'  = @(1.0, 2.0)
    'bug fixes' = @(0.5, 1.0)
    'deps'      = @(0.5, 1.0)
    'test'      = @(0.25, 0.5)
}
# Legacy point-state file from older gh-tool versions; only removed during vc.
$VERSIONED_STATE_FILE_NAME = '.gh-tool-version.json'
$VERSIONED_CHANGELOG_HEADING = '# **' + [char]0x2261 + ' CHANGELOG**'
$VERSIONED_CHANGELOG_STAR = [string][char]0x2B29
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

function Get-VersionedItemPoints {
    param(
        [Parameter(Mandatory)][string]$Section,
        [AllowEmptyString()][string]$Item = ''
    )
    if (-not $VERSIONED_POINT_RANGES.Contains($Section)) { return 0.0 }
    $range = $VERSIONED_POINT_RANGES[$Section]
    $min = [double]$range[0]
    $max = [double]$range[1]
    $words = @($Item -split '\s+' | Where-Object { $_ })
    if ($words.Count -le 3) { $value = $min }
    elseif ($words.Count -le 7) { $value = ($min + $max) / 2.0 }
    else { $value = $max }
    return [math]::Round($value, 2)
}

function Get-VersionedSectionsPoints {
    param([Parameter(Mandatory)]$Sections)
    $total = 0.0
    $bySection = [ordered]@{}
    foreach ($name in $VERSIONED_SECTION_ORDER) {
        if (-not $VERSIONED_POINT_RANGES.Contains($name)) { continue }
        $sum = 0.0
        foreach ($item in $Sections[$name]) { $sum += Get-VersionedItemPoints -Section $name -Item $item }
        if ($sum -gt 0) {
            $bySection[$name] = [math]::Round($sum, 2)
            $total += $sum
        }
    }
    return [pscustomobject]@{ Total = [math]::Round($total, 2); BySection = $bySection }
}

function Get-VersionedFractionLetter {
    param([double]$Fraction = 0.0)
    $value = [math]::Round($Fraction, 2)
    if ($value -le 0) { return '' }
    if ($value -gt 0.99) { $value = 0.99 }
    foreach ($letter in $VERSIONED_LETTERS) {
        $band = $VERSIONED_LETTER_BANDS[$letter]
        if ($value -ge [double]$band[0] -and $value -le [double]$band[1]) { return [string]$letter }
    }
    return 'g'
}

function Get-VersionedChangelogEntries {
    param([Parameter(Mandatory)][string]$Root)
    $entries = [System.Collections.Generic.List[object]]::new()
    $path = Join-Path $Root $CHANGELOG_FILE_NAME
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $entries.ToArray() }
    $text = [System.IO.File]::ReadAllText($path)
    $version = $null
    $sections = $null
    $currentSection = $null
    foreach ($line in ($text -split "`r?`n")) {
        $heading = [regex]::Match($line, '^\s*##\s*(?:\[\s*)?v(?<version>\d+\.\d+\.\d+[a-z]?)(?:\s*\])?\s*$')
        if ($heading.Success) {
            if ($null -ne $version) {
                $entries.Add([pscustomobject]@{ Version = [string]$version; Sections = $sections })
            }
            $version = $heading.Groups['version'].Value.ToLowerInvariant()
            $sections = New-VersionedSectionTable
            $currentSection = $null
            continue
        }
        if ($null -eq $version) { continue }
        $labelMatch = [regex]::Match($line, '^\s*\*\*(?<label>[^*]+)\*\*\s*$')
        if ($labelMatch.Success) {
            $candidate = ($labelMatch.Groups['label'].Value -replace '^[^A-Za-z]+', '')
            $candidate = (($candidate.Trim() -replace '\s+', ' ').ToLowerInvariant())
            if ($VERSIONED_SECTION_ALIASES.ContainsKey($candidate)) {
                $currentSection = [string]$VERSIONED_SECTION_ALIASES[$candidate]
            }
            else { $currentSection = $null }
            continue
        }
        if ($null -eq $currentSection) { continue }
        if ($line -match '^\s*---\s*$') { $currentSection = $null; continue }
        $itemMatch = [regex]::Match($line, '^\s*[-*]\s+(?<item>.+?)\s*$')
        if ($itemMatch.Success) {
            [void]$sections[$currentSection].Add($itemMatch.Groups['item'].Value.ToLowerInvariant())
        }
    }
    if ($null -ne $version) {
        $entries.Add([pscustomobject]@{ Version = [string]$version; Sections = $sections })
    }
    return $entries.ToArray()
}

function Get-VersionedEntryItemScores {
    param([Parameter(Mandatory)]$Sections)
    $items = [System.Collections.Generic.List[object]]::new()
    foreach ($name in $VERSIONED_SECTION_ORDER) {
        if (-not $VERSIONED_POINT_RANGES.Contains($name)) { continue }
        foreach ($item in $Sections[$name]) {
            $words = @($item -split '\s+' | Where-Object { $_ }).Count
            $items.Add([pscustomobject]@{
                    Section = $name
                    Item    = [string]$item
                    Words   = $words
                    Points  = (Get-VersionedItemPoints -Section $name -Item $item)
                })
        }
    }
    return $items.ToArray()
}

function Get-VersionedAccumulatedPoints {
    param(
        [Parameter(Mandatory)][string]$Root,
        [AllowNull()]$Latest
    )
    if ($null -eq $Latest) { return 0.0 }
    $entries = @(Get-VersionedChangelogEntries -Root $Root)
    if ($entries.Count -eq 0) { return 0.0 }
    $hasLatest = $false
    foreach ($entry in $entries) {
        if ([string]$entry.Version -eq [string]$Latest.Full) { $hasLatest = $true; break }
    }
    if (-not $hasLatest) { return 0.0 }
    $accumulated = 0.0
    $previous = $null
    for ($i = $entries.Count - 1; $i -ge 0; $i--) {
        $entry = $entries[$i]
        $parsed = $null
        if ($entry.Version -match '^(?<major>\d+)\.(?<minor>\d+)\.(?<patch>\d+)(?<letter>[a-z]?)$') {
            $parsed = New-SemanticVersionObject -Major ([int]$Matches['major']) -Minor ([int]$Matches['minor']) -Patch ([int]$Matches['patch']) -Letter ([string]$Matches['letter'])
        }
        $points = [double](Get-VersionedSectionsPoints -Sections $entry.Sections).Total
        if ($entry.Sections['breaking'].Count -gt 0) {
            $accumulated = 0.0
            $previous = $parsed
            continue
        }
        $reset = $false
        if ($null -ne $previous -and $null -ne $parsed) {
            if ($parsed.Major -ne $previous.Major) {
                $reset = $true
            }
            elseif ($parsed.Minor -ne $previous.Minor) {
                $sequentialMinor = ($parsed.Minor -eq ($previous.Minor + 1)) -and ($parsed.Patch -eq 0)
                $reachesThreshold = (($accumulated + $points) -ge $VERSIONED_MINOR_THRESHOLD)
                if (-not ($sequentialMinor -and $reachesThreshold)) { $reset = $true }
            }
            elseif ($parsed.Patch -lt $previous.Patch -or $parsed.Patch -gt ($previous.Patch + 1)) {
                $reset = $true
            }
        }
        if ($reset) { $accumulated = 0.0 }
        if ($points -gt 0) {
            $accumulated = [math]::Round(($accumulated + $points) % $VERSIONED_MINOR_THRESHOLD, 2)
        }
        $previous = $parsed
    }
    return [math]::Round($accumulated, 2)
}

function Get-VersionedPointTimeline {
    param(
        [Parameter(Mandatory)][string]$Root,
        [AllowNull()]$Latest
    )
    $result = [pscustomobject]@{ Available = $false; Accumulated = 0.0; Entries = @() }
    if ($null -eq $Latest) { return $result }
    $entries = @(Get-VersionedChangelogEntries -Root $Root)
    if ($entries.Count -eq 0) { return $result }
    $hasLatest = $false
    foreach ($entry in $entries) {
        if ([string]$entry.Version -eq [string]$Latest.Full) { $hasLatest = $true; break }
    }
    if (-not $hasLatest) { return $result }
    $result.Available = $true
    $timeline = [System.Collections.Generic.List[object]]::new()
    $accumulated = 0.0
    $previous = $null
    for ($i = $entries.Count - 1; $i -ge 0; $i--) {
        $entry = $entries[$i]
        $parsed = $null
        if ($entry.Version -match '^(?<major>\d+)\.(?<minor>\d+)\.(?<patch>\d+)(?<letter>[a-z]?)$') {
            $parsed = New-SemanticVersionObject -Major ([int]$Matches['major']) -Minor ([int]$Matches['minor']) -Patch ([int]$Matches['patch']) -Letter ([string]$Matches['letter'])
        }
        $scores = Get-VersionedSectionsPoints -Sections $entry.Sections
        $points = [double]$scores.Total
        $reset = ''
        if ($entry.Sections['breaking'].Count -gt 0) {
            $accumulated = 0.0
            $reset = 'breaking section'
            $previous = $parsed
            $timeline.Add([pscustomobject]@{ Version = [string]$entry.Version; Points = $points; Reset = $reset; Accumulated = 0.0; Items = @(Get-VersionedEntryItemScores -Sections $entry.Sections) })
            continue
        }
        if ($null -ne $previous -and $null -ne $parsed) {
            if ($parsed.Major -ne $previous.Major) { $reset = 'out-of-band major version' }
            elseif ($parsed.Minor -ne $previous.Minor) {
                $sequentialMinor = ($parsed.Minor -eq ($previous.Minor + 1)) -and ($parsed.Patch -eq 0)
                if (-not ($sequentialMinor -and (($accumulated + $points) -ge $VERSIONED_MINOR_THRESHOLD))) { $reset = 'out-of-band minor version' }
            }
            elseif ($parsed.Patch -lt $previous.Patch -or $parsed.Patch -gt ($previous.Patch + 1)) { $reset = 'out-of-band patch version' }
        }
        if ($reset) { $accumulated = 0.0 }
        if ($points -gt 0) {
            $accumulated = [math]::Round(($accumulated + $points) % $VERSIONED_MINOR_THRESHOLD, 2)
        }
        $timeline.Add([pscustomobject]@{
                Version = [string]$entry.Version; Points = $points; Reset = $reset
                Accumulated = $accumulated; Items = @(Get-VersionedEntryItemScores -Sections $entry.Sections)
            })
        $previous = $parsed
    }
    $result.Entries = $timeline.ToArray()
    $result.Accumulated = [math]::Round($accumulated, 2)
    return $result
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
        [Parameter(Mandatory)][ValidateSet('major', 'minor', 'patch', 'letter')][string]$Level,
        [double]$Fraction = 0.0
    )
    $fractionLetter = Get-VersionedFractionLetter -Fraction $Fraction
    if ($null -eq $Latest) {
        switch ($Level) {
            'major' { return '1.0.0' }
            'minor' { return "0.1.0$fractionLetter" }
            'patch' { return "0.0.1$fractionLetter" }
            default {
                if ($fractionLetter) { return "0.0.1$fractionLetter" }
                return '0.0.1a'
            }
        }
    }
    $major = [int]$Latest.Major
    $minor = [int]$Latest.Minor
    $patch = [int]$Latest.Patch
    $letter = [string]$Latest.Letter
    switch ($Level) {
        'major' { $major++; $minor = 0; $patch = 0; $letter = '' }
        'minor' { $minor++; $patch = 0; $letter = $fractionLetter }
        'patch' { $patch++; $letter = $fractionLetter }
        'letter' {
            if ($fractionLetter) {
                $newIndex = [array]::IndexOf($VERSIONED_LETTERS, $fractionLetter)
                if (-not $letter) { $letter = $fractionLetter }
                else {
                    $currentIndex = [array]::IndexOf($VERSIONED_LETTERS, $letter)
                    if ($currentIndex -lt 0) { $patch++; $letter = '' }
                    elseif ($newIndex -le $currentIndex) {
                        if ($currentIndex -lt ($VERSIONED_LETTERS.Count - 1)) {
                            $letter = [string]$VERSIONED_LETTERS[$currentIndex + 1]
                        }
                        else { $patch++; $letter = '' }
                    }
                    else { $letter = $fractionLetter }
                }
            }
            else {
                $index = [array]::IndexOf($VERSIONED_LETTERS, $letter)
                if (-not $letter) { $letter = [string]$VERSIONED_LETTERS[0] }
                elseif ($index -ge 0 -and $index -lt ($VERSIONED_LETTERS.Count - 1)) { $letter = [string]$VERSIONED_LETTERS[$index + 1] }
                else { $patch++; $letter = '' }
            }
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
        [Parameter(Mandatory)]$Sections
    )
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add("## [ v$Version ]")
    foreach ($name in $VERSIONED_SECTION_ORDER) {
        if (-not $Sections.Contains($name) -or $Sections[$name].Count -eq 0) { continue }
        $lines.Add('')
        $lines.Add("**${VERSIONED_CHANGELOG_STAR} ${name}**")
        $lines.Add('')
        foreach ($item in $Sections[$name]) { $lines.Add("- $item") }
    }
    return ($lines -join "`n")
}

function Update-VersionedChangelogFile {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$Section
    )
    $path = Join-Path $Root $CHANGELOG_FILE_NAME
    $existing = if (Test-Path -LiteralPath $path -PathType Leaf) { [System.IO.File]::ReadAllText($path) } else { '' }
    $body = $existing
    if ($body -match '(?is)^\s*#\s+[^\r\n]*changelog[^\r\n]*(?:\r?\n)+') {
        $body = $body.Substring($Matches[0].Length)
    }
    elseif ($body -match '(?is)^\s*#\s+[^\r\n]*changelog[^\r\n]*') {
        $body = $body.Substring($Matches[0].Length).TrimStart("`r", "`n")
    }
    $body = $body.Trim()
    while ($body -match '(?s)^---[ \t]*(?:\r?\n)+') {
        $body = $body.Substring($Matches[0].Length).TrimStart()
    }
    $body = $body.TrimEnd()
    $chunks = [System.Collections.Generic.List[string]]::new()
    $chunks.Add($VERSIONED_CHANGELOG_HEADING)
    $chunks.Add('---')
    $chunks.Add($Section.Trim())
    if ($body) {
        $chunks.Add('---')
        $chunks.Add($body)
    }
    $text = ($chunks -join "`n`n") + "`n"
    [System.IO.File]::WriteAllText($path, $text, [System.Text.UTF8Encoding]::new($false))
}

function Show-VersionedPointsExplanation {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)]$Options
    )
    $latest = Get-LatestVersionNumber -Root $Root
    $timeline = Get-VersionedPointTimeline -Root $Root -Latest $latest
    $latestLabel = if ($latest) { "v$($latest.Full)" } else { 'none' }
    Write-Host ''
    Write-Host "  Commit points derived from $CHANGELOG_FILE_NAME (latest $latestLabel)" -ForegroundColor Cyan
    if (-not $timeline.Available) {
        Write-Host '    No changelog entry matches the latest version; accumulated points start at 0.00.' -ForegroundColor DarkGray
    }
    foreach ($entry in $timeline.Entries) {
        $resetText = if ($entry.Reset) { "  reset: $($entry.Reset)" } else { '' }
        Write-Host ("    v{0,-12} {1,6:0.00} points  accumulated {2,6:0.00}{3}" -f $entry.Version, [double]$entry.Points, [double]$entry.Accumulated, $resetText)
        foreach ($item in $entry.Items) {
            Write-Host ("      {0,-10} {1,6:0.00}  ({2} words) {3}" -f $item.Section, [double]$item.Points, $item.Words, $item.Item) -ForegroundColor DarkGray
        }
        if ($entry.Reset) {
            Write-Host ("      {0,-10} {1,6:0.00}  ({2} words) {3}" -f 'breaking', [double]$entry.Points, '-', 'triggered major reset') -ForegroundColor DarkGray
        }
    }
    $thresholdText = ([double]$VERSIONED_MINOR_THRESHOLD).ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
    $accumulatedText = ([double]$timeline.Accumulated).ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
    Write-Host ''
    Write-Host "    Accumulated: $accumulatedText/$thresholdText toward next minor" -ForegroundColor Green
    $entryCount = $timeline.Entries.Count
    if ($Options.Recalc) {
        Write-Host ("    Recalculated from {0} changelog release entr{1}; no state file is needed." -f $entryCount, $(if ($entryCount -eq 1) { 'y' } else { 'ies' })) -ForegroundColor Green
    }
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

function Test-VersionedCommitTemplate {
    param([AllowEmptyString()][string]$Message = '')
    if ([string]::IsNullOrWhiteSpace($Message)) { return $false }
    $lines = $Message -split "`r?`n"
    if ($lines.Count -lt 3) { return $false }
    if ($lines[0] -notmatch $CONVENTIONAL_SUBJECT_PATTERN) { return $false }
    $body = ($lines[1..($lines.Count - 1)] -join "`n")
    return [bool]($body -match '(?m)^v\d+\.\d+\.\d+[a-z]?$')
}

function Confirm-VersionedCommitTemplate {
    param([AllowEmptyString()][string]$Message = '')
    if (Test-VersionedCommitTemplate -Message $Message) { return }
    throw (New-ToolException -Message 'Commit body must obey the mandatory vc versioning template.' -Hint "Use c, cm, sh, or vc (they generate the template):`n<type>(<scope>): <short imperative summary>`n`nv<major>.<minor>.<patch>[letter]`n`n<generated sections, when any>`nThe body always carries the version line and the versioned sections.")
}

function Invoke-QuickVersionedCommit {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Versioned commit'
    $options = $Context.Options
    $root = $Context.Repository.Root
    Enter-Step -Report $Context.Report -Name $stepName

    if ($options.Explain -or $options.Recalc) {
        Show-VersionedPointsExplanation -Root $root -Options $options
        $detail = if ($options.Recalc) { 'recalculated points from changelog (no commit)' } else { 'explained points from changelog (no commit)' }
        Complete-Step -Context $Context -Name $stepName -Detail $detail
        return
    }

    $status = Invoke-GitCommand -Arguments @('status', '--porcelain=v1') -WorkingDirectory $root
    $entries = @(ConvertFrom-PorcelainEntries -Lines @($status.Output))
    if ($entries.Count -eq 0) {
        throw (New-ToolException -Message 'Nothing to commit: the working tree is clean.' -Hint 'Make a change first, then run vc again.')
    }

    $words = @($options.Values | Where-Object { $_ })
    if ($words.Count -eq 0) {
        $suggestion = Get-SuggestedCommitMessage -Entries $entries
        $words = @([string]$suggestion.Message)
    }
    $inputParts = Split-VersionedInput -Words $words
    $subjectInfo = Resolve-VersionedSubject -SubjectText $inputParts.Subject
    $sections = ConvertTo-VersionedSections -Text $inputParts.Sections
    Add-VersionedAutoSections -Sections $sections -Type $subjectInfo.Type -Subject $subjectInfo.Subject

    $featureFixCount = $sections['whats new'].Count + $sections['bug fixes'].Count
    $isBreaking = $subjectInfo.Breaking -or ($sections['breaking'].Count -gt 0) -or ($subjectInfo.Subject -match '^breaking\b|\bmajor rewrite\b') -or ($featureFixCount -gt 50)
    $isHotfix = $subjectInfo.Hotfix -or (Test-VersionedHotfixText -Text $inputParts.Sections)
    $pointInfo = Get-VersionedSectionsPoints -Sections $sections
    $latest = Get-LatestVersionNumber -Root $root
    $accumulated = Get-VersionedAccumulatedPoints -Root $root -Latest $latest

    $releasePoints = [double]$pointInfo.Total
    $versionFraction = [math]::Round($releasePoints - [math]::Floor($releasePoints), 2)
    if ($versionFraction -lt 0) { $versionFraction = 0.0 }
    if ($isBreaking) {
        $level = 'major'
        $newAccumulated = 0.0
        $versionFraction = 0.0
    }
    else {
        $candidate = [math]::Round($accumulated + $releasePoints, 2)
        if ($isHotfix) {
            # Explicit hotfix/micro-fix always advances the letter on the current patch.
            $level = 'letter'
            $newAccumulated = $candidate
        }
        elseif ($candidate -ge $VERSIONED_MINOR_THRESHOLD) {
            $level = 'minor'
            $newAccumulated = [math]::Round($candidate % $VERSIONED_MINOR_THRESHOLD, 2)
        }
        elseif ($releasePoints -ge 1.0) {
            # Whole-point part bumps the numeric patch; any fractional part sets the letter.
            $level = 'patch'
            $newAccumulated = $candidate
        }
        else {
            # Fractional release under 1 point keeps the patch and takes the band letter.
            $level = 'letter'
            $newAccumulated = $candidate
        }
    }

    $version = Get-NextVersionedVersion -Latest $latest -Level $level -Fraction $versionFraction
    $previous = if ($latest) { "v$($latest.Full)" } else { 'none' }
    $invariant = [System.Globalization.CultureInfo]::InvariantCulture
    $pointsText = $releasePoints.ToString('0.00', $invariant)
    $accumulatedText = $newAccumulated.ToString('0.00', $invariant)
    $thresholdText = ([double]$VERSIONED_MINOR_THRESHOLD).ToString('0.00', $invariant)
    $progressText = "$accumulatedText/$thresholdText toward next minor"
    $bumpText = "$level bump from $previous, $pointsText points, $progressText"
    $commitMessage = Format-VersionedCommitMessage -SubjectInfo $subjectInfo -Version $version -Sections $sections
    $changelogEntry = Format-VersionedChangelogEntry -Version $version -Sections $sections

    if ($options.DryRun) {
        Write-LogDryRun "version v$version ($bumpText)"
        foreach ($line in ($commitMessage -split "`n")) { Write-LogDryRun "  $line" }
        Write-LogDryRun "prepend to ${CHANGELOG_FILE_NAME}:"
        foreach ($line in ($changelogEntry -split "`n")) { Write-LogDryRun "  $line" }
        $legacyStatePath = Join-Path $root $VERSIONED_STATE_FILE_NAME
        if (Test-Path -LiteralPath $legacyStatePath -PathType Leaf) {
            Write-LogDryRun "remove legacy ${VERSIONED_STATE_FILE_NAME} (points are derived from ${CHANGELOG_FILE_NAME})"
        }
        $pushText = if ($options.NoPush) { 'no push (--no-push)' } else { "push '$($Context.TargetBranch)'" }
        Write-LogDryRun "stage all, commit changes with $CHANGELOG_FILE_NAME in one commit, $pushText"
        Complete-Step -Context $Context -Name $stepName -Detail "v$version planned"
        return
    }

    if ($options.AutoBranch -and -not $options.Branch -and $Context.TargetBranch -eq $Context.Repository.DefaultBranch) {
        $options.Message = $commitMessage
        Resolve-AutomaticBranch -Options $options -Repository $Context.Repository
        if ($options.Branch) {
            Invoke-BranchSwitch -Context $Context
            $Context.TargetBranch = $options.Branch
        }
    }
    Update-VersionedChangelogFile -Root $root -Section $changelogEntry
    $legacyStatePath = Join-Path $root $VERSIONED_STATE_FILE_NAME
    if (Test-Path -LiteralPath $legacyStatePath -PathType Leaf) {
        Remove-Item -LiteralPath $legacyStatePath -Force
        Write-LogInfo "Removed legacy ${VERSIONED_STATE_FILE_NAME}; points are derived from ${CHANGELOG_FILE_NAME}."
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

    if (-not $options.NoPush) {
        Invoke-BranchPush -Context $Context
    }
    if ($options.Pr) {
        Invoke-PullRequestCreation -Context $Context
    }

    Show-VersionedMessageBlock -Title "v$version ($bumpText)" -Text $commitMessage
    Show-VersionedMessageBlock -Title "changelog v$version" -Text $changelogEntry
    Write-Host ''
    Write-Host "  commit       $mainHash" -ForegroundColor Green
    Write-Host "  files        changes + $CHANGELOG_FILE_NAME (one commit)"
    Complete-Step -Context $Context -Name $stepName -Detail "v$version ($mainHash)"
}

Register-QuickAction -Name 'versioned' -Handler 'Invoke-QuickVersionedCommit' -Scope 'repo'
Register-ShortcutEntry (New-ShortcutEntry 'vc' 'Ship and commit' 'vc <subject> [section: item; ...]' 'versioned single commit: short plain title, body sections also in changelog, auto vX.Y.Z[letter], push (--no-push keeps local)' {
        param($Words)
        return (New-ActionParameters 'versioned' $Words)
    })
