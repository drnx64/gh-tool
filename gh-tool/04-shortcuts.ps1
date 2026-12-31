# ----------------------------------------------------------------------------
# Shortcut layer: short verbs that translate to the parameters above
# ----------------------------------------------------------------------------
# Usage:  .\gh-tool.ps1 sh "fix login"      (or just: g sh "fix login"  after:  .\gh-tool.ps1 ins)
# Every verb is unique. A verb maps either to existing parameters (-Message, -Pr, ...) or to
# -Action <name> -Values ..., which the quick-action section further down implements.
# Words after the verb are joined into the message/title, so quotes are optional.
# Long flags (--dry-run, --yes, --draft, --branch x) can follow any verb.

function Join-ShortcutWords {
    param([AllowEmptyCollection()][string[]]$Words = @())
    return ((@($Words) -join ' ').Trim())
}

function Test-IsPositiveInteger {
    param([AllowEmptyString()][AllowNull()][string]$Text)
    return [bool]($Text -match '^[1-9][0-9]{0,8}$')
}

function New-ShortcutEntry {
    param(
        [Parameter(Mandatory)][string]$Verb,
        [Parameter(Mandatory)][string]$Group,
        [Parameter(Mandatory)][string]$Usage,
        [Parameter(Mandatory)][string]$Summary,
        [Parameter(Mandatory)][scriptblock]$Map
    )
    return [pscustomobject]@{ Verb = $Verb; Group = $Group; Usage = $Usage; Summary = $Summary; Map = $Map }
}

function New-ActionParameters {
    param(
        [Parameter(Mandatory)][string]$Action,
        [AllowEmptyCollection()][string[]]$Words = @()
    )
    return @{ Action = $Action; Values = [string[]]@($Words) }
}

function Get-RequiredWord {
    param(
        [AllowEmptyCollection()][string[]]$Words = @(),
        [Parameter(Mandatory)][int]$Index,
        [Parameter(Mandatory)][string]$Usage
    )
    $items = @($Words)
    if ($items.Count -le $Index) {
        throw (New-ToolException -Message 'This shortcut needs a value.' -Hint "Usage: $Usage")
    }
    return [string]$items[$Index]
}

function Get-ShortcutNumberAndRest {
    param([AllowEmptyCollection()][string[]]$Words = @())
    $items = @($Words)
    if ($items.Count -gt 0 -and (Test-IsPositiveInteger $items[0])) {
        return [pscustomobject]@{ Number = [int]$items[0]; Rest = @($items | Select-Object -Skip 1) }
    }
    return [pscustomobject]@{ Number = 0; Rest = $items }
}

$script:SHORTCUTS = @(
    New-ShortcutEntry 'sh' 'Ship and commit' 'sh [subject] [section: item; ...]' 'stage all, run the mandatory versioned commit (vc template, one commit with changelog), push, open a PR, arm auto-merge (branches off main for you)' {
        param($Words)
        $parameters = New-ActionParameters 'versioned' $Words
        $parameters.Pr = $true
        $parameters.AutoMerge = $true
        $parameters.AutoBranch = $true
        return $parameters
    }
    New-ShortcutEntry 'c' 'Ship and commit' 'c [subject] [section: item; ...]' 'stage all, run the mandatory versioned commit (vc template, one commit with changelog), push the current branch' {
        param($Words)
        return (New-ActionParameters 'versioned' $Words)
    }
    New-ShortcutEntry 'cm' 'Ship and commit' 'cm [subject] [section: item; ...]' 'stage all, run the mandatory versioned commit locally (vc template, one commit with changelog), no push' {
        param($Words)
        $parameters = New-ActionParameters 'versioned' $Words
        $parameters.NoPush = $true
        return $parameters
    }
    New-ShortcutEntry 'am' 'Ship and commit' 'am [message]' 'fold all changes into the last commit and force-push with lease' {
        param($Words)
        $text = Join-ShortcutWords $Words
        $parameters = @{ Amend = $true; All = $true; Force = $true }
        if ($text) { $parameters.Message = $text }
        return $parameters
    }
    New-ShortcutEntry 'push' 'Ship and commit' 'push [--force]' 'push the current branch without committing or opening a pull request' {
        param($Words)
        return (New-ActionParameters 'push' $Words)
    }
    New-ShortcutEntry 'ps' 'Ship and commit' 'ps [--force]' 'alias for push' {
        param($Words)
        return (New-ActionParameters 'push' $Words)
    }
    New-ShortcutEntry 'pr' 'Ship and commit' 'pr [title]' 'push the current branch and open a pull request' {
        param($Words)
        $text = Join-ShortcutWords $Words
        $parameters = @{ Pr = $true }
        if ($text) { $parameters.PrTitle = $text }
        return $parameters
    }
    New-ShortcutEntry 'tg' 'Ship and commit' 'tg <tag>' 'create and push an annotated tag' {
        param($Words)
        return @{ Tag = (Get-RequiredWord $Words 0 'tg v1.2.0') }
    }
    New-ShortcutEntry 'rel' 'Ship and commit' 'rel <tag>' 'tag, push, and publish a GitHub release with generated notes' {
        param($Words)
        return @{ Tag = (Get-RequiredWord $Words 0 'rel v1.2.0'); Release = $true }
    }

    New-ShortcutEntry 'st' 'Look around' 'st' 'branch, working tree, ahead/behind, open PRs' {
        param($Words)
        return @{ Status = $true }
    }
    New-ShortcutEntry 'lo' 'Look around' 'lo [count] [text]' 'recent commits; a number sets the count, words filter messages' {
        param($Words)
        $parameters = @{ Log = $true }
        $textWords = [System.Collections.Generic.List[string]]::new()
        foreach ($word in @($Words)) {
            if (Test-IsPositiveInteger $word) { $parameters.Count = [int]$word } else { $textWords.Add($word) }
        }
        if ($textWords.Count -gt 0) { $parameters.Grep = ($textWords -join ' ') }
        return $parameters
    }
    New-ShortcutEntry 'df' 'Look around' 'df [paths] [--staged] [--stat]' 'working tree diff (--staged, --stat, --between main)' {
        param($Words)
        $parameters = @{ Diff = $true }
        if (@($Words).Count -gt 0) { $parameters.Path = [string[]]@($Words) }
        return $parameters
    }
    New-ShortcutEntry 'sy' 'Look around' 'sy' 'fetch everything and fast-forward the current branch' {
        param($Words)
        return @{ Sync = $true }
    }
    New-ShortcutEntry 'cf' 'Look around' 'cf [abort|mine|theirs [files]]' 'show merge/rebase state and conflicted files; abort backs out; mine/theirs keeps one side' {
        param($Words)
        return (New-ActionParameters 'conflicts' $Words)
    }

    New-ShortcutEntry 'gw' 'Branches' 'gw [add <branch> [--from <ref>] | remove <branch|path> [--force] | prune | list]' 'git worktrees under <repo>-worktrees next to the repository' {
        param($Words)
        return (New-ActionParameters 'worktree' $Words)
    }
    New-ShortcutEntry 'br' 'Branches' 'br <name>' 'switch to a branch, creating it if missing (br - goes back)' {
        param($Words)
        $name = Get-RequiredWord $Words 0 'br <branch>'
        if ($name -eq '-') { return @{ Checkout = '-' } }
        return @{ Switch = (@($Words) -join '-') }
    }
    New-ShortcutEntry 'ck' 'Branches' 'ck <ref>' 'check out a branch, tag, or commit (never creates)' {
        param($Words)
        return @{ Checkout = (Get-RequiredWord $Words 0 'ck <ref>') }
    }
    New-ShortcutEntry 'bl' 'Branches' 'bl' 'list local branches with last commit and upstream state' {
        param($Words)
        return (New-ActionParameters 'branches' $Words)
    }
    New-ShortcutEntry 'bd' 'Branches' 'bd <name>' 'delete a branch locally and on the remote (asks first)' {
        param($Words)
        return (New-ActionParameters 'delbranch' $Words)
    }
    New-ShortcutEntry 'cl' 'Branches' 'cl' 'delete local branches that are merged or whose upstream is gone' {
        param($Words)
        return (New-ActionParameters 'cleanup' $Words)
    }

    New-ShortcutEntry 'un' 'History' 'un [count]' 'undo the last commit(s), keeping the changes staged' {
        param($Words)
        return (New-ActionParameters 'undo' $Words)
    }
    New-ShortcutEntry 'rv' 'History' 'rv <commit>' 'revert a commit and push the revert' {
        param($Words)
        return (New-ActionParameters 'revert' $Words)
    }
    New-ShortcutEntry 'ss' 'History' 'ss [message]' 'stash everything, untracked files included' {
        param($Words)
        return (New-ActionParameters 'stash' $Words)
    }
    New-ShortcutEntry 'sp' 'History' 'sp' 'pop the latest stash' {
        param($Words)
        return (New-ActionParameters 'stashpop' $Words)
    }
    New-ShortcutEntry 'sl' 'History' 'sl' 'list stashes' {
        param($Words)
        return (New-ActionParameters 'stashlist' $Words)
    }
    New-ShortcutEntry 'pl' 'History' 'pl' 'pull with rebase and autostash' {
        param($Words)
        return (New-ActionParameters 'pull' $Words)
    }
    New-ShortcutEntry 'rb' 'History' 'rb [base]' 'fetch and rebase onto the default (or given) branch' {
        param($Words)
        return (New-ActionParameters 'rebase' $Words)
    }
    New-ShortcutEntry 'us' 'History' 'us <paths>' 'unstage paths, keeping the edits' {
        param($Words)
        $paths = [string[]]@($Words)
        if ($paths.Count -eq 0) { throw (New-ToolException -Message 'us needs at least one path.' -Hint 'Usage: us <paths>') }
        return @{ Restore = $true; Staged = $true; Path = $paths }
    }
    New-ShortcutEntry 'rs' 'History' 'rs <paths>' 'throw away changes to paths (asks first)' {
        param($Words)
        $paths = [string[]]@($Words)
        if ($paths.Count -eq 0) { throw (New-ToolException -Message 'rs needs at least one path.' -Hint 'Usage: rs <paths>') }
        return @{ Restore = $true; Force = $true; Path = $paths }
    }

    New-ShortcutEntry 'pv' 'Pull requests' 'pv [number]' 'pull request status with checks' {
        param($Words)
        $parsed = Get-ShortcutNumberAndRest $Words
        $parameters = @{ PrStatus = $true }
        if ($parsed.Number -gt 0) { $parameters.PrNumber = $parsed.Number }
        return $parameters
    }
    New-ShortcutEntry 'wt' 'Pull requests' 'wt [number]' 'wait for the pull request checks to finish' {
        param($Words)
        $parsed = Get-ShortcutNumberAndRest $Words
        $parameters = @{ Watch = $true }
        if ($parsed.Number -gt 0) { $parameters.PrNumber = $parsed.Number }
        return $parameters
    }
    New-ShortcutEntry 'ub' 'Pull requests' 'ub [number]' 'merge the base branch into the pull request branch' {
        param($Words)
        $parsed = Get-ShortcutNumberAndRest $Words
        $parameters = @{ UpdateBranch = $true }
        if ($parsed.Number -gt 0) { $parameters.PrNumber = $parsed.Number }
        return $parameters
    }
    New-ShortcutEntry 'bs' 'Pull requests' 'bs <base> <number>' 're-target a pull request onto another base branch' {
        param($Words)
        $items = @($Words)
        $baseName = Get-RequiredWord $items 0 'bs <base> <number>'
        $parameters = @{ Base = $baseName }
        if ($items.Count -gt 1 -and (Test-IsPositiveInteger $items[1])) { $parameters.PrNumber = [int]$items[1] }
        return $parameters
    }
    New-ShortcutEntry 'mg' 'Pull requests' 'mg [number] [--squash|--rebase]' 'merge the pull request, delete its branch, return to main' {
        param($Words)
        return (New-ActionParameters 'merge' $Words)
    }
    New-ShortcutEntry 'co' 'Pull requests' 'co [number] <text>' 'comment on a pull request or issue' {
        param($Words)
        return (New-ActionParameters 'comment' $Words)
    }
    New-ShortcutEntry 'cx' 'Pull requests' 'cx [number]' 'close a pull request or issue' {
        param($Words)
        return (New-ActionParameters 'close' $Words)
    }
    New-ShortcutEntry 'ro' 'Pull requests' 'ro [number]' 'reopen a pull request or issue' {
        param($Words)
        return (New-ActionParameters 'reopen' $Words)
    }
    New-ShortcutEntry 'lb' 'Pull requests' 'lb [number] <labels>' 'add labels (comma or space separated)' {
        param($Words)
        return (New-ActionParameters 'label' $Words)
    }
    New-ShortcutEntry 'rr' 'Pull requests' 'rr [number] <users>' 'request reviewers on a pull request' {
        param($Words)
        return (New-ActionParameters 'reviewers' $Words)
    }

    New-ShortcutEntry 'is' 'Issues and CI' 'is <title>' 'create an issue (--issue-body for details)' {
        param($Words)
        $text = Join-ShortcutWords $Words
        if (-not $text) { throw (New-ToolException -Message 'is needs a title.' -Hint 'Usage: is crash on empty input') }
        return @{ Issue = $true; IssueTitle = $text }
    }
    New-ShortcutEntry 'il' 'Issues and CI' 'il' 'list open issues' {
        param($Words)
        return (New-ActionParameters 'issues' $Words)
    }
    New-ShortcutEntry 'wf' 'Issues and CI' 'wf' 'recent workflow runs for this branch' {
        param($Words)
        return (New-ActionParameters 'runs' $Words)
    }
    New-ShortcutEntry 'rn' 'Issues and CI' 'rn' 're-run the failed jobs of the latest run on this branch' {
        param($Words)
        return (New-ActionParameters 'rerun' $Words)
    }

    New-ShortcutEntry 'in' 'Repositories' 'in [name] [template]' 'new project: setup wizard when run alone, then git init + GitHub repo + origin + first commit + push (--public, --yes skips prompts)' {
        param($Words)
        return (New-ActionParameters 'init' $Words)
    }
    New-ShortcutEntry 'cn' 'Repositories' 'cn <owner/repo> [folder]' 'clone with the selected account' {
        param($Words)
        return (New-ActionParameters 'clone' $Words)
    }
    New-ShortcutEntry 'fk' 'Repositories' 'fk [owner/repo]' 'fork a repository (defaults to this one)' {
        param($Words)
        return (New-ActionParameters 'fork' $Words)
    }
    New-ShortcutEntry 'rp' 'Repositories' 'rp [count]' 'list your repositories, most recently updated first' {
        param($Words)
        return (New-ActionParameters 'repos' $Words)
    }
    New-ShortcutEntry 'rd' 'Repositories' 'rd <owner/repo>' 'delete a GitHub repository (asks you to type its name)' {
        param($Words)
        return (New-ActionParameters 'repodel' $Words)
    }
    New-ShortcutEntry 'vs' 'Repositories' 'vs <public|private>' 'change this repository visibility' {
        param($Words)
        return (New-ActionParameters 'visibility' $Words)
    }
    New-ShortcutEntry 'gi' 'Repositories' 'gi <files> [--public]' 'share files as a gist (secret unless --public)' {
        param($Words)
        return (New-ActionParameters 'gist' $Words)
    }
    New-ShortcutEntry 'pg' 'Repositories' 'pg' 'turn on GitHub Pages for the default branch and print the URL' {
        param($Words)
        return (New-ActionParameters 'pages' $Words)
    }

    New-ShortcutEntry 'ig' 'Files and safety' 'ig <templates>' 'add .gitignore rules: base web node python dotnet java windows vscode' {
        param($Words)
        return (New-ActionParameters 'ignore' $Words)
    }
    New-ShortcutEntry 'lc' 'Files and safety' 'lc [mit|unlicense]' 'write a LICENSE file' {
        param($Words)
        return (New-ActionParameters 'license' $Words)
    }
    New-ShortcutEntry 'sc' 'Files and safety' 'sc [history [count]]' 'scan staged (or changed) files for tokens and keys; history scans past commits' {
        param($Words)
        return (New-ActionParameters 'scan' $Words)
    }
    New-ShortcutEntry 'hk' 'Files and safety' 'hk [status|install|remove]' 'pre-commit hook that runs the secret scan even when committing with plain git' {
        param($Words)
        return (New-ActionParameters 'hooks' $Words)
    }

    New-ShortcutEntry 'ac' 'Accounts' 'ac' 'list accounts' {
        param($Words)
        return @{ Accounts = $true }
    }
    New-ShortcutEntry 'au' 'Accounts' 'au <id|none>' 'use this account from now on' {
        param($Words)
        return @{ Accounts = $true; SetActive = (Get-RequiredWord $Words 0 'au <id>') }
    }
    New-ShortcutEntry 'at' 'Accounts' 'at <id>' 'paste and store a PAT (input hidden)' {
        param($Words)
        return @{ Accounts = $true; TokenFor = (Get-RequiredWord $Words 0 'at <id>') }
    }
    New-ShortcutEntry 'av' 'Accounts' 'av' 'check every PAT: owner, scopes, expiry' {
        param($Words)
        return @{ Accounts = $true; Verify = $true }
    }
    New-ShortcutEntry 'aa' 'Accounts' 'aa <id>' 'add an account' {
        param($Words)
        return @{ Accounts = $true; AddAccount = (Get-RequiredWord $Words 0 'aa <id>') }
    }
    New-ShortcutEntry 'ar' 'Accounts' 'ar <id>' 'remove an account and its PAT' {
        param($Words)
        return @{ Accounts = $true; RemoveAccount = (Get-RequiredWord $Words 0 'ar <id>') }
    }
    New-ShortcutEntry 'an' 'Accounts' 'an <old> <new>' 'rename an account, keeping its PAT' {
        param($Words)
        $items = @($Words)
        $first = Get-RequiredWord $items 0 'an <old> <new>'
        $renameValue = if ($items.Count -gt 1) { "$first=$($items[1])" } else { $first }
        return @{ Accounts = $true; Rename = $renameValue }
    }
    New-ShortcutEntry 'ap' 'Accounts' 'ap [id|none]' 'pin an account to this repository (no id shows the pin)' {
        param($Words)
        return (New-ActionParameters 'pin' $Words)
    }
    New-ShortcutEntry 'ae' 'Accounts' 'ae' 'encrypt stored PATs with Windows DPAPI' {
        param($Words)
        return (New-ActionParameters 'encrypt' $Words)
    }
    New-ShortcutEntry 'ab' 'Accounts' 'ab [restore] [path]' 'password-encrypted backup of accounts; ab restore [path] brings it back' {
        param($Words)
        return (New-ActionParameters 'accountbackup' $Words)
    }

    New-ShortcutEntry 'cfg' 'Tool' 'cfg [key] [value]' 'show or change settings (mergeMethod, protectedBranches)' {
        param($Words)
        return (New-ActionParameters 'config' $Words)
    }
    New-ShortcutEntry 'ver' 'Tool' 'ver' 'tool version and file location' {
        param($Words)
        return (New-ActionParameters 'version' $Words)
    }
    New-ShortcutEntry 'ins' 'Tool' 'ins [remove|show]' 'install the g launcher and tab completion into your PowerShell profile' {
        param($Words)
        return (New-ActionParameters 'install' $Words)
    }
    New-ShortcutEntry 'h' 'Tool' 'h [verb]' 'this cheat sheet, or details for one verb' {
        param($Words)
        return (New-ActionParameters 'help' $Words)
    }
)

$SHORTCUT_HELP_WORDS = @('help', '--help', '-h')

# Built once so a duplicate verb fails loudly at load time instead of silently shadowing another.
$script:SHORTCUT_INDEX = @{}
foreach ($shortcutEntry in $SHORTCUTS) {
    if ($SHORTCUT_INDEX.ContainsKey($shortcutEntry.Verb)) {
        throw "gh-tool: duplicate shortcut verb '$($shortcutEntry.Verb)'."
    }
    $SHORTCUT_INDEX[$shortcutEntry.Verb] = $shortcutEntry
}

function Register-ShortcutEntry {
    param([Parameter(Mandatory)]$Entry)
    if ($SHORTCUT_INDEX.ContainsKey($Entry.Verb)) {
        throw "gh-tool: duplicate shortcut verb '$($Entry.Verb)'."
    }
    $script:SHORTCUTS = @($script:SHORTCUTS) + $Entry
    $SHORTCUT_INDEX[$Entry.Verb] = $Entry
}

function Find-ShortcutEntry {
    param([AllowEmptyString()][string]$Token)
    if ([string]::IsNullOrEmpty($Token)) { return $null }
    if ($SHORTCUT_HELP_WORDS -contains $Token) { return $SHORTCUT_INDEX['h'] }
    return $SHORTCUT_INDEX[$Token]
}

function Split-ShortcutTokens {
    param([AllowEmptyCollection()][string[]]$Tokens = @())
    $items = @($Tokens)
    $words = [System.Collections.Generic.List[string]]::new()
    $flags = @{}
    $index = 0

    while ($index -lt $items.Count) {
        $token = $items[$index]
        if ($token.StartsWith('--') -and $token.Length -gt 2) {
            $split = Split-GnuOptionToken -Token $token
            $option = $GNU_OPTION_TABLE[$split.Name]
            if ($null -eq $option) {
                throw (New-ToolException -Message "Unknown option '$($split.Name)'." -Hint 'Run "h" for the shortcut list. Long options follow the -Parameter names: --dry-run, --yes, --draft, --branch <name>.')
            }
            $index++

            if ($option.ValueKind -eq 'None') {
                $flags[$option.Parameter] = if ($option.ContainsKey('Value')) { $option.Value } else { $true }
                continue
            }

            $values = [System.Collections.Generic.List[string]]::new()
            if ($null -ne $split.InlineValue) { $values.Add($split.InlineValue) }
            $canTakeMore = $option.ValueKind -eq 'List' -or $values.Count -eq 0
            while ($canTakeMore -and $index -lt $items.Count -and -not $items[$index].StartsWith('--')) {
                $values.Add($items[$index])
                $index++
                $canTakeMore = $option.ValueKind -eq 'List'
            }
            if ($values.Count -eq 0) {
                throw (New-ToolException -Message "Option '$($split.Name)' requires a value.")
            }
            $flags[$option.Parameter] = if ($option.ValueKind -eq 'List') { [string[]]$values } else { $values[0] }
            continue
        }
        if ($token -match '^-[A-Za-z]') {
            throw (New-ToolException -Message "Unexpected option '$token'." -Hint 'After a shortcut verb use long options such as --dry-run or --yes. Single-dash PowerShell parameters go before the verb.')
        }
        $words.Add($token)
        $index++
    }
    return [pscustomobject]@{ Words = @($words); Flags = $flags }
}

function Convert-ShortcutToParameters {
    param(
        [Parameter(Mandatory)]$Entry,
        [AllowEmptyCollection()][string[]]$Tokens = @()
    )
    $split = Split-ShortcutTokens -Tokens $Tokens
    $parameters = & $Entry.Map $split.Words
    foreach ($name in $split.Flags.Keys) { $parameters[$name] = $split.Flags[$name] }
    return $parameters
}

function Resolve-ForwardedConflicts {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$Parameters)
    # A draft pull request cannot be auto-merged, so a shortcut that arms auto-merge gives way to --draft.
    $isDraft = $Parameters.Contains('Draft') -and [bool]$Parameters['Draft']
    if ($isDraft -and $Parameters.Contains('AutoMerge')) { $Parameters.Remove('AutoMerge') }
}

function Show-QuickHelp {
    param([AllowEmptyString()][string]$Verb = '')

    if ($Verb) {
        $entry = Find-ShortcutEntry -Token $Verb
        if (-not $entry) {
            throw (New-ToolException -Message "No shortcut named '$Verb'." -Hint 'Run "h" for the full list.')
        }
        Write-Host ''
        Write-Host ('  {0}' -f $entry.Usage) -ForegroundColor Cyan
        Write-Host ('  {0}' -f $entry.Summary)
        if (Get-Variable -Name GH_TOOL_VERB_EXAMPLES -Scope Script -ErrorAction SilentlyContinue) {
            $examples = $GH_TOOL_VERB_EXAMPLES[$Verb]
            if ($examples) {
                Write-Host ''
                Write-Host '  Examples' -ForegroundColor Yellow
                foreach ($example in @($examples)) {
                    Write-Host ('    gh-tool {0}' -f $example) -ForegroundColor Gray
                }
            }
        }
        if (Get-Variable -Name GH_TOOL_VERB_SCOPES -Scope Script -ErrorAction SilentlyContinue) {
            $scopeEntry = @($GH_TOOL_VERB_SCOPES | Where-Object { ([string]$_.Verb) -match "(^|[\s/])$([regex]::Escape($Verb))($|[\s/])" }) | Select-Object -First 1
            if ($scopeEntry) {
                Write-Host ''
                Write-Host ('  Token scopes: {0}' -f $scopeEntry.Scopes) -ForegroundColor DarkGray
            }
        }
        return
    }

    Write-Host ''
    Write-Host "$TOOL_NAME $TOOL_VERSION shortcuts" -ForegroundColor Cyan
    foreach ($group in ($SHORTCUTS | Group-Object -Property Group)) {
        Write-Host ''
        Write-Host ('  {0}' -f $group.Name) -ForegroundColor Yellow
        foreach ($entry in $group.Group) {
            Write-Host ('    {0,-34}' -f $entry.Usage) -ForegroundColor Green -NoNewline
            Write-Host $entry.Summary -ForegroundColor Gray
        }
    }
    Write-Host ''
    Write-Host '  MANDATORY commit template: c, cm and sh all run the versioned vc commit.' -ForegroundColor Yellow
    Write-Host '  The commit body must obey the vc template (conventional title, vX.Y.Z[letter], sections).' -ForegroundColor DarkGray
    Write-Host '  Words after a verb need no quotes: g sh fix login redirect' -ForegroundColor DarkGray
    Write-Host '  Any verb takes --dry-run, --yes, --json, --compact, --cache-ttl <s>, --account <id>, --draft, --branch <name>, ...' -ForegroundColor DarkGray
    Write-Host '  More verbs: run, checks, release, labels, milestones, projects, secrets, vars, search, api.  h <verb> shows examples.' -ForegroundColor DarkGray
    Write-Host '  First time: .\gh-tool.ps1 ins   installs the short "g" command and tab completion.' -ForegroundColor DarkGray
}

function ConvertTo-CommandTokens {
    param([AllowEmptyString()][string]$Line = '')
    $tokens = [System.Collections.Generic.List[string]]::new()
    foreach ($match in [regex]::Matches($Line, '"([^"]*)"|''([^'']*)''|(\S+)')) {
        if ($match.Groups[1].Success) { $tokens.Add($match.Groups[1].Value) }
        elseif ($match.Groups[2].Success) { $tokens.Add($match.Groups[2].Value) }
        else { $tokens.Add($match.Groups[3].Value) }
    }
    return [string[]]@($tokens)
}

function Test-CanPromptUser {
    if (-not [Environment]::UserInteractive) { return $false }
    try { return -not [Console]::IsInputRedirected }
    catch { return $false }
}

function Start-InteractiveShell {
    Show-QuickHelp
    if (-not (Test-CanPromptUser)) { return }

    Write-Host ''
    Write-Host '  Type a shortcut (for example: sh fix login). q quits.' -ForegroundColor Cyan
    while ($true) {
        $line = Read-Host 'g'
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line.Trim() -in @('q', 'quit', 'exit')) { break }
        $lineTokens = ConvertTo-CommandTokens -Line $line
        & $script:ToolEntryPath @lineTokens
    }
}
