<#
.SYNOPSIS
    Git and GitHub shortcuts in PowerShell: short verbs (sh, c, st, mg ...) for commit, push, branch, pull request, release, review, undo and account handling.

.DESCRIPTION
    Run  .\gh-tool.ps1 h  for the cheat sheet of every verb, and  h <verb>  for one verb.
    Words after a verb need no quotes:  .\gh-tool.ps1 sh fix login redirect
    The first run offers to install a short  g  command:  g sh fix login redirect

    Layout: this file holds the parameters, the loader, and the entry point. The code lives in
    the gh-tool\ folder next to it (numbered modules, loaded in order). Keep them together, or
    run build-single-file.ps1 to bundle everything into one file.

    Short verbs are unique and map to the parameters below. The long options (-Message, --all,
    --pr ...) keep working. Commands that stay on this computer need no token. The identity of
    a run is picked per run: --account, the account pinned to the repository, the active
    account, then a legacy GITHUB_TOKEN. Tokens are masked in every log line, are never written
    to git config, and are encrypted with DPAPI on Windows. Every commit is scanned for secrets,
    destructive actions ask first (--yes skips the question), and  oops  undoes the last tool action.

    Long options run one action per call: a commit workflow, one inspection, one review action,
    one account action, repository creation, or one quick action (-Action <name>).
    Full verb reference: gh-tool-commands.md. Per-repository settings: .gh-tool.json.

    MANDATORY VERSIONED COMMIT TEMPLATE: every commit goes through the vc versioning
    template. c, cm, sh, and vc all generate it; any other commit message must obey it:
        <type>(<scope>): <short imperative summary>

        v<major>.<minor>.<patch>[letter]

        <generated lowercase sections, when any>
    The tool rejects a commit body without a conventional title and version line.

.PARAMETER Message
    Commit message. The body must obey the mandatory vc versioning template: a
    conventional title, a vX.Y.Z[letter] line, and optional lowercase sections.
    Prefer c, cm, sh, or vc, which generate the template for you.

.PARAMETER Type
    Conventional commit type, added to the subject as "<type>: <message>".

.PARAMETER Scope
    Conventional commit scope, rendered as "<type>(<scope>): <message>".

.PARAMETER All
    Stage all untracked and modified files (git add -A) before committing.

.PARAMETER Amend
    Rewrite the last commit instead of adding a new one.

.PARAMETER Path
    Files or directories to stage before committing.

.PARAMETER Force
    Force push using --force-with-lease.

.PARAMETER Branch
    Branch to switch to, or create from the current HEAD, before committing and pushing.

.PARAMETER From
    Base ref for a newly created -Branch.

.PARAMETER Pr
    Create a pull request from the target branch into the repository default branch after pushing.

.PARAMETER PrTitle
    Pull request title.

.PARAMETER PrBody
    Pull request body.

.PARAMETER Draft
    Create the pull request as a draft.

.PARAMETER AutoMerge
    After -Pr, enable auto-merge (squash-free merge commit) so the pull request merges once required checks pass.

.PARAMETER Issue
    Create a GitHub issue.

.PARAMETER IssueTitle
    Issue title.

.PARAMETER IssueBody
    Issue body.

.PARAMETER Tag
    Create an annotated tag at HEAD and push it.

.PARAMETER Release
    Create a GitHub Release from the tag with generated release notes.

.PARAMETER RepoCreate
    Create a GitHub repository with this name and stop; runs instead of the repository workflow and needs no commits.
    Running "in" with no name starts a short setup wizard (name, description, visibility, ignore templates);
    --yes skips the prompts and uses the defaults.

.PARAMETER RepoDescription
    Repository description shown on GitHub.

.PARAMETER RepoPublic
    Make the new repository public; without it the repository is private.

.PARAMETER Status
    Print a repository summary: branch, working tree, ahead/behind counts, open pull requests.

.PARAMETER Account
    GitHub account this run acts as.

.PARAMETER Accounts
    Account management, which runs instead of the repository workflow and needs no git repository.

.PARAMETER SetActive
    Make the account id it receives the default for later runs, so -Account does not have to be repeated.

.PARAMETER TokenFor
    Prompt for the PAT of the account id it receives and store it in gh-accounts.json.

.PARAMETER AddAccount
    Register another account id (empty PAT) so a token can be added to it.

.PARAMETER RemoveAccount
    Delete the account id it receives from gh-accounts.json, including its stored PAT. Clears the active account when it was the active one.

.PARAMETER Rename
    Give an account a new id, keeping its PAT and keeping the active-account marker pointed at it.

.PARAMETER Verify
    Ask GitHub who every stored PAT belongs to: reports ok/mismatch/failure per account and corrects a stored login that no longer matches the token.

.PARAMETER Checkout
    Check out any ref: a branch, a tag, or a commit hash.

.PARAMETER Switch
    Move to a branch, creating it when neither the local nor the remote copy exists.

.PARAMETER Sync
    Fetch every remote with --prune, then fast-forward the current branch from its upstream.

.PARAMETER Log
    Show the most recent commits (one line each, with decorations).

.PARAMETER Diff
    Show the working tree diff, the staged diff with -Staged, or a range with -Between.

.PARAMETER Show
    Show one commit, tag, or tree with "git show".

.PARAMETER CheckIgnore
    Report which ignore rule matches a path, or state that nothing ignores it.

.PARAMETER Restore
    Discard changes.

.PARAMETER Grep
    Search the tracked files with "git grep -n".

.PARAMETER Count
    How many commits -Log prints.

.PARAMETER Staged
    With -Diff, read the index instead of the working tree.

.PARAMETER Stat
    Print the diffstat instead of the full patch.

.PARAMETER Between
    Diff range for -Diff.

.PARAMETER PrStatus
    Print the pull request for the current branch: title, head and base, state, mergeability, the check-run rollup, requested reviewers, and the size of the change.

.PARAMETER Watch
    Follow the checks until they finish, then report.

.PARAMETER Base
    Re-target a pull request onto another base branch (the "Edit" button on the pull request page).

.PARAMETER UpdateBranch
    Merge the current base branch into the pull request branch with the GitHub "Update branch" action, for a pull request that is behind.

.PARAMETER PrNumber
    Pull request number for the review actions.

.PARAMETER Timeout
    Seconds -Watch keeps polling before giving up.

.PARAMETER Yes
    Confirm destructive actions (restore, force-push to a protected branch, delete) without asking.

.PARAMETER AllowSecrets
    Commit even when the secret scan flags something (for fake or test values).

.PARAMETER AutoBranch
    When on the default branch, create a branch named from the commit message first.

.PARAMETER AutoType
    Pick the conventional commit type (feat, fix, docs, ...) from the message and the changed paths.

.PARAMETER AutoMessage
    Write the commit message from the changed files when none is given.

.PARAMETER NoPush
    Commit locally and skip the push.

.PARAMETER KeepBranch
    With the merge verb, keep the pull request branch instead of deleting it.

.PARAMETER SkipChecks
    Skip the pre-commit checks listed in .gh-tool.json.

.PARAMETER AllowLarge
    Commit files above the size limit, or paths such as node_modules.

.PARAMETER Apply
    With the update verb (up), download the newer version and replace the tool files, keeping accounts, settings and undo history.

.PARAMETER Edit
    Alias: -e. Show the pull request title and body and let you change them before sending.

.PARAMETER MergeMethod
    merge, squash, or rebase.

.PARAMETER Action
    Internal: the quick action a shortcut verb maps to.

.PARAMETER Values
    Internal: the words that follow a shortcut verb.

.PARAMETER DryRun
    Print every action without changing the repository or calling a GitHub API endpoint.

.PARAMETER VerboseLog
    Print debug lines, including every git command and API endpoint.

.EXAMPLE
    .\gh-tool.ps1 sh fix login redirect
    New branch, commit, push, pull request, auto-merge.

.EXAMPLE
    .\gh-tool.ps1 c tweak copy --no-push
    Commit everything on the current branch, no push (cm does the same).

.EXAMPLE
    .\gh-tool.ps1 -m "fix(ui): drop legacy" -a --pr --draft
    The long-option form of a commit that opens a draft pull request.

.EXAMPLE
    .\gh-tool.ps1 mg --squash
    Merge the current branch's pull request, delete the branch, return to main.

.EXAMPLE
    .\gh-tool.ps1 oops
    Undo the last thing the tool did in this repository.

.NOTES
    Accounts live in gh-accounts.json next to this script (never inside a repository).
    Classic token scope: repo. Fine-grained: Contents, Pull requests, Issues read/write.
    The first use each calendar day checks the cfg updateUrl address for a newer version
    (remembered in gh-tool.state.json) and asks whether to update; Enter means yes.
    Run "up" any time to check explicitly, bypassing the daily limit.
    Commit body template is MANDATORY: conventional title + vX.Y.Z[letter] (use vc/c/cm/sh).
    Platform verbs: run, checks, release, labels, milestones, projects, secrets, vars, search, api.
    Global flags: --dry-run, --yes, --json, --compact, --cache-ttl <seconds>; h <verb> shows examples.
    Rate limits come from API response headers and warn below 10% remaining.
    Exit codes: 0 success (warnings included), 1 failure.
    Version: 3.0.0
#>
#Requires -Version 5.1
[CmdletBinding(PositionalBinding = $false, DefaultParameterSetName = 'Workflow')]
param(
    [Parameter(ParameterSetName = 'Workflow')]
    [Alias('m')]
    [ValidateNotNullOrEmpty()]
    [string]$Message,

    [Parameter(ParameterSetName = 'Workflow')]
    [switch]$Amend,

    [Parameter(ParameterSetName = 'Workflow')]
    [Alias('t')]
    [ArgumentCompleter({
        param($commandName, $parameterName, $wordToComplete)
        @('feat', 'fix', 'docs', 'chore', 'refactor', 'test', 'perf', 'style', 'build', 'ci', 'revert',
            'f', 'fx', 'd', 'ch', 't', 'rf', 'pf', 's', 'b', 'rl') | Where-Object { $_ -like "$wordToComplete*" }
    })]
    [string]$Type,

    [Parameter(ParameterSetName = 'Workflow')]
    [Alias('s')]
    [ArgumentCompleter({
        param($commandName, $parameterName, $wordToComplete)
        @('ui', 'data', 'pipeline', 'logic', 'server', 'build', 'deps', 'tooling', 'icons', 'ci',
            'u', 'd', 'p', 'lg', 's', 'b', 'dp', 'tl', 'ic') | Where-Object { $_ -like "$wordToComplete*" }
    })]
    [string]$Scope,

    [Parameter(ParameterSetName = 'Workflow')]
    [Alias('a')]
    [switch]$All,

    [Parameter(ParameterSetName = 'Workflow')]
    [Parameter(ParameterSetName = 'Inspect')]
    [Alias('p')]
    [string[]]$Path,

    [Parameter(ParameterSetName = 'Workflow')]
    [Parameter(ParameterSetName = 'Inspect')]
    [Alias('f')]
    [switch]$Force,

    [Parameter(ParameterSetName = 'Workflow')]
    [Alias('b')]
    [ValidateNotNullOrEmpty()]
    [ArgumentCompleter({
        param($commandName, $parameterName, $wordToComplete)
        & git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>$null |
            Where-Object { $_ -like "$wordToComplete*" }
    })]
    [string]$Branch,

    [Parameter(ParameterSetName = 'Workflow')]
    [ValidateNotNullOrEmpty()]
    [ArgumentCompleter({
        param($commandName, $parameterName, $wordToComplete)
        & git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>$null |
            Where-Object { $_ -like "$wordToComplete*" }
    })]
    [string]$From,

    [Parameter(ParameterSetName = 'Workflow')]
    [switch]$Pr,

    [Parameter(ParameterSetName = 'Workflow')]
    [string]$PrTitle,

    [Parameter(ParameterSetName = 'Workflow')]
    [string]$PrBody,

    [Parameter(ParameterSetName = 'Workflow')]
    [switch]$Draft,

    [Parameter(ParameterSetName = 'Workflow')]
    [switch]$AutoMerge,

    [Parameter(ParameterSetName = 'Workflow')]
    [switch]$Issue,

    [Parameter(ParameterSetName = 'Workflow')]
    [string]$IssueTitle,

    [Parameter(ParameterSetName = 'Workflow')]
    [string]$IssueBody,

    [Parameter(ParameterSetName = 'Workflow')]
    [string]$Tag,

    [Parameter(ParameterSetName = 'Workflow')]
    [switch]$Release,

    [Parameter(ParameterSetName = 'Repo', Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$RepoCreate,

    [Parameter(ParameterSetName = 'Repo')]
    [Parameter(ParameterSetName = 'Quick')]
    [string]$RepoDescription,

    [Parameter(ParameterSetName = 'Repo')]
    [Parameter(ParameterSetName = 'Quick')]
    [switch]$RepoPublic,

    [Parameter(ParameterSetName = 'Inspect')]
    [ValidateNotNullOrEmpty()]
    [ArgumentCompleter({
        param($commandName, $parameterName, $wordToComplete)
        & git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>$null |
            Where-Object { $_ -like "$wordToComplete*" }
    })]
    [string]$Checkout,

    [Parameter(ParameterSetName = 'Inspect')]
    [ValidateNotNullOrEmpty()]
    [ArgumentCompleter({
        param($commandName, $parameterName, $wordToComplete)
        & git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>$null |
            Where-Object { $_ -like "$wordToComplete*" }
    })]
    [string]$Switch,

    [Parameter(ParameterSetName = 'Inspect')]
    [switch]$Sync,

    [Parameter(ParameterSetName = 'Inspect')]
    [switch]$Log,

    [Parameter(ParameterSetName = 'Inspect')]
    [switch]$Diff,

    [Parameter(ParameterSetName = 'Inspect')]
    [ValidateNotNullOrEmpty()]
    [string]$Show,

    [Parameter(ParameterSetName = 'Inspect')]
    [ValidateNotNullOrEmpty()]
    [string]$CheckIgnore,

    [Parameter(ParameterSetName = 'Inspect')]
    [switch]$Restore,

    [Parameter(ParameterSetName = 'Inspect')]
    [string]$Grep,

    [Parameter(ParameterSetName = 'Inspect')]
    [ValidateRange(1, 500)]
    [int]$Count = 15,

    [Parameter(ParameterSetName = 'Inspect')]
    [switch]$Staged,

    [Parameter(ParameterSetName = 'Inspect')]
    [switch]$Stat,

    [Parameter(ParameterSetName = 'Inspect')]
    [ValidateNotNullOrEmpty()]
    [string]$Between,

    [Parameter(ParameterSetName = 'Review')]
    [switch]$PrStatus,

    # Watch, PrNumber, and Timeout are global so checks/run/pr automation work.
    [switch]$Watch,

    [Parameter(ParameterSetName = 'Review')]
    [ValidateNotNullOrEmpty()]
    [string]$Base,

    [Parameter(ParameterSetName = 'Review')]
    [switch]$UpdateBranch,

    [Alias('n')]
    [ValidateRange(0, 1000000)]
    [int]$PrNumber = 0,

    [ValidateRange(5, 7200)]
    [int]$Timeout = 900,

    [Parameter(ParameterSetName = 'Status', Mandatory)]
    [switch]$Status,

    # -Account is deliberately not tied to a parameter set: one identity follows the run
    # through every workflow, inspection, review, and account action.
    [ValidateNotNullOrEmpty()]
    [ArgumentCompleter({
        param($commandName, $parameterName, $wordToComplete)
        $scriptPath = (Get-Command $commandName -ErrorAction SilentlyContinue).Source
        if (-not $scriptPath) { return }
        $accountsFile = Join-Path (Split-Path -Parent $scriptPath) 'gh-accounts.json'
        if (-not (Test-Path -LiteralPath $accountsFile)) { return }
        @((Get-Content -LiteralPath $accountsFile -Raw | ConvertFrom-Json).accounts) |
            ForEach-Object { $_.id } | Where-Object { $_ -like "$wordToComplete*" }
    })]
    [string]$Account,

    [Parameter(ParameterSetName = 'Accounts')]
    [switch]$Accounts,

    [Parameter(ParameterSetName = 'Accounts')]
    [string]$SetActive,

    [Parameter(ParameterSetName = 'Accounts')]
    [string]$TokenFor,

    [Parameter(ParameterSetName = 'Accounts')]
    [string]$AddAccount,

    [Parameter(ParameterSetName = 'Accounts')]
    [string]$RemoveAccount,

    [Parameter(ParameterSetName = 'Accounts')]
    [string]$Rename,

    [Parameter(ParameterSetName = 'Accounts')]
    [switch]$Verify,

    [Parameter(ParameterSetName = 'Quick', Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Action,

    [Parameter(ParameterSetName = 'Quick')]
    [string[]]$Values = @(),

    # Global flags: they belong to every parameter set, like -Account and -DryRun.
    [Alias('y')]
    [switch]$Yes,

    [switch]$AllowSecrets,

    [switch]$AutoBranch,

    [switch]$AutoType,

    [switch]$AutoMessage,

    [switch]$NoPush,

    [switch]$KeepBranch,

    [switch]$SkipChecks,

    [switch]$AllowLarge,

    [switch]$Apply,

    [Alias('e')]
    [switch]$Edit,

    [ValidateSet('merge', 'squash', 'rebase')]
    [string]$MergeMethod,

    [switch]$DryRun,

    [Alias('ExplainPoints')]
    [switch]$Explain,

    [switch]$Recalc,

    [switch]$Json,

    [switch]$Compact,

    [ValidateRange(0, 86400)]
    [int]$CacheTtl = 0,

    [string]$Ref,

    [string[]]$Inputs = @(),

    [string]$Method,

    [string]$Body,

    [string]$Org,

    [string]$Owner,

    [string]$Color,

    [string]$Description,

    [string]$Title,

    [string]$Notes,

    [string]$Value,

    [switch]$Checks,

    [switch]$Prerelease,

    [string]$DueOn,

    [string]$NewName,

    [Alias('v')]
    [switch]$VerboseLog,

    [Parameter(ValueFromRemainingArguments)]
    [string[]]$RemainingArguments = @(),

    [Parameter(DontShow)]
    [switch]$BootstrapCompleted
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:ToolEntryPath = $PSCommandPath
$script:ToolDirectoryPath = $PSScriptRoot
# ---- module: 01-constants.ps1 ----
# ----------------------------------------------------------------------------
# Constants
# ----------------------------------------------------------------------------
$TOOL_NAME = 'gh-tool'
$TOOL_VERSION = '3.0.0'
$TOOL_REPO_URL = 'https://github.com/drnx64/gh-tool'
$TOOL_REPO_ZIP_URL = 'https://github.com/drnx64/gh-tool/archive/refs/heads/main.zip'
$GITHUB_API_BASE_URL = 'https://api.github.com'
# Testing seam: GH_TOOL_API_URL may point at https://... or at a local http://127.0.0.1 mock.
if ($env:GH_TOOL_API_URL -match '^(https://|http://(127\.0\.0\.1|localhost)(:\d+)?(/|$))') {
    $GITHUB_API_BASE_URL = $env:GH_TOOL_API_URL.TrimEnd('/')
}
$GITHUB_WEB_BASE_URL = 'https://github.com'
$GITHUB_API_VERSION = '2022-11-28'
$GITHUB_API_TIMEOUT_SECONDS = 30
$GITHUB_API_MAX_ATTEMPTS = 3
$GITHUB_API_RETRY_BASE_SECONDS = 1
$CHECK_POLL_INTERVAL_SECONDS = 10
$USER_AGENT = "$TOOL_NAME.ps1/$TOOL_VERSION"
$TOKEN_VARIABLE_NAME = 'GITHUB_TOKEN'
$ENV_FILE_NAME = '.env'
$TOOL_IGNORE_FILE_NAME = '.gh-toolignore'
$ACCOUNTS_FILE_NAME = 'gh-accounts.json'
$ACCOUNTS_BACKUP_FILE_NAME = 'gh-accounts.backup.json'
$ACCOUNTS_BACKUP_FORMAT = 'gh-tool-accounts-backup'
$ACCOUNTS_BACKUP_ITERATIONS = 120000
$STATE_FILE_NAME = 'gh-tool.state.json'
$TOOL_DATA_FILE_NAMES = @($ACCOUNTS_FILE_NAME, $ACCOUNTS_BACKUP_FILE_NAME, $STATE_FILE_NAME, 'gh-tool.journal.json', 'gh-tool.cache.json')
$TOKEN_ENCRYPTED_PREFIX = 'dpapi:'
$SKILL_FILE_NAME = 'SKILL.md'
$SKILL_PLACEHOLDER_SCRIPT_PATH = 'C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1'
$SKILL_PLACEHOLDER_ROOT_PATH = 'C:\Users\ADMIN\Projects\.opencode\gh-tool'
$SKILL_TARGETS = @(
    @{ Name = 'OpenCode';    Id = 'opencode'; Parts = @('.opencode', 'skills', 'gh-tool', 'SKILL.md') }
    @{ Name = 'Claude Code'; Id = 'claude';   Parts = @('.claude', 'skills', 'gh-tool', 'SKILL.md') }
    @{ Name = 'Codex';       Id = 'codex';    Parts = @('.codex', 'skills', 'gh-tool', 'SKILL.md') }
)
$DEFAULT_BRANCH_CACHE_DAYS = 7
$PROFILE_BLOCK_START = '# >>> gh-tool launcher (managed by gh-tool.ps1 ins) >>>'
$PROFILE_BLOCK_END = '# <<< gh-tool launcher <<<'
$TOOL_SETTING_DEFAULTS = [ordered]@{
    mergeMethod       = 'merge'
    protectedBranches = 'main,master,develop,dev'
    maxFileMegabytes  = '5'
    updateUrl         = 'https://raw.githubusercontent.com/drnx64/gh-tool/main/gh-tool/01-constants.ps1'
}
$ACCOUNT_ID_PATTERN = '^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$'
$ACCOUNT_CLEAR_VALUES = @('none', 'clear', 'off', '')
$SEED_ACCOUNT_IDS = @('drnx64', 'chqrlzz-dev')
$DEFAULT_REMOTE_NAME = 'origin'
$FALLBACK_DEFAULT_BRANCH = 'main'
$MAX_LISTED_PULL_REQUESTS = 100
$MAX_ERROR_DETAIL_LINES = 6
$LOG_TAG_WIDTH = 11
$TREE_INDENT = '           '
$GIT_NETWORK_OPTIONS = @('-c', 'http.lowSpeedLimit=1000', '-c', 'http.lowSpeedTime=60')
$GIT_REMOTE_PROBE_OPTIONS = @('-c', 'http.lowSpeedLimit=1000', '-c', 'http.lowSpeedTime=15')

$GLYPH_BRANCH = [string][char]0x2523
$GLYPH_LAST = [string][char]0x2517
$GLYPH_SUCCESS = [string][char]0x2714
$GLYPH_FAILURE = [string][char]0x2716
$GLYPH_WARNING = [string][char]0x26A0
$GLYPH_PLANNED = [string][char]0x25CB
$GLYPH_RULE = [string][char]0x2500

$LOG_LEVEL_COLORS = @{
    INFO    = 'Cyan'
    SUCCESS = 'Green'
    WARN    = 'Yellow'
    ERROR   = 'Red'
    DEBUG   = 'DarkGray'
    DRYRUN  = 'Magenta'
}

$GNU_OPTION_TABLE = @{
    '--message'     = @{ Parameter = 'Message';    ValueKind = 'Single' }
    '--amend'       = @{ Parameter = 'Amend';      ValueKind = 'None' }
    '--type'        = @{ Parameter = 'Type';       ValueKind = 'Single' }
    '--scope'       = @{ Parameter = 'Scope';      ValueKind = 'Single' }
    '--all'         = @{ Parameter = 'All';        ValueKind = 'None' }
    '--path'        = @{ Parameter = 'Path';       ValueKind = 'List' }
    '--paths'       = @{ Parameter = 'Path';       ValueKind = 'List' }
    '--force'       = @{ Parameter = 'Force';      ValueKind = 'None' }
    '--branch'      = @{ Parameter = 'Branch';     ValueKind = 'Single' }
    '--from'        = @{ Parameter = 'From';       ValueKind = 'Single' }
    '--pr'          = @{ Parameter = 'Pr';         ValueKind = 'None' }
    '--pr-title'    = @{ Parameter = 'PrTitle';    ValueKind = 'Single' }
    '--pr-body'     = @{ Parameter = 'PrBody';     ValueKind = 'Single' }
    '--draft'       = @{ Parameter = 'Draft';      ValueKind = 'None' }
    '--auto-merge'  = @{ Parameter = 'AutoMerge';  ValueKind = 'None' }
    '--issue'       = @{ Parameter = 'Issue';      ValueKind = 'None' }
    '--issue-title' = @{ Parameter = 'IssueTitle'; ValueKind = 'Single' }
    '--issue-body'  = @{ Parameter = 'IssueBody';  ValueKind = 'Single' }
    '--tag'         = @{ Parameter = 'Tag';        ValueKind = 'Single' }
    '--release'     = @{ Parameter = 'Release';    ValueKind = 'None' }
    '--repo-create' = @{ Parameter = 'RepoCreate'; ValueKind = 'Single' }
    '--repo-description' = @{ Parameter = 'RepoDescription'; ValueKind = 'Single' }
    '--repo-public' = @{ Parameter = 'RepoPublic'; ValueKind = 'None' }
    '--status'      = @{ Parameter = 'Status';     ValueKind = 'None' }
    '--checkout'    = @{ Parameter = 'Checkout';   ValueKind = 'Single' }
    '--switch'      = @{ Parameter = 'Switch';     ValueKind = 'Single' }
    '--sync'        = @{ Parameter = 'Sync';       ValueKind = 'None' }
    '--log'         = @{ Parameter = 'Log';        ValueKind = 'None' }
    '--diff'        = @{ Parameter = 'Diff';       ValueKind = 'None' }
    '--show'        = @{ Parameter = 'Show';       ValueKind = 'Single' }
    '--check-ignore' = @{ Parameter = 'CheckIgnore'; ValueKind = 'Single' }
    '--restore'     = @{ Parameter = 'Restore';    ValueKind = 'None' }
    '--grep'        = @{ Parameter = 'Grep';       ValueKind = 'Single' }
    '--count'       = @{ Parameter = 'Count';      ValueKind = 'Single' }
    '--staged'      = @{ Parameter = 'Staged';     ValueKind = 'None' }
    '--stat'        = @{ Parameter = 'Stat';       ValueKind = 'None' }
    '--between'     = @{ Parameter = 'Between';    ValueKind = 'Single' }
    '--pr-status'   = @{ Parameter = 'PrStatus';   ValueKind = 'None' }
    '--watch'       = @{ Parameter = 'Watch';      ValueKind = 'None' }
    '--base'        = @{ Parameter = 'Base';       ValueKind = 'Single' }
    '--update-branch' = @{ Parameter = 'UpdateBranch'; ValueKind = 'None' }
    '--number'      = @{ Parameter = 'PrNumber';   ValueKind = 'Single' }
    '--timeout'     = @{ Parameter = 'Timeout';    ValueKind = 'Single' }
    '--account'     = @{ Parameter = 'Account';    ValueKind = 'Single' }
    '--accounts'    = @{ Parameter = 'Accounts';   ValueKind = 'None' }
    '--set-active'  = @{ Parameter = 'SetActive';  ValueKind = 'Single' }
    '--token-for'   = @{ Parameter = 'TokenFor';   ValueKind = 'Single' }
    '--add-account' = @{ Parameter = 'AddAccount'; ValueKind = 'Single' }
    '--remove-account' = @{ Parameter = 'RemoveAccount'; ValueKind = 'Single' }
    '--rename'       = @{ Parameter = 'Rename';      ValueKind = 'Single' }
    '--verify'      = @{ Parameter = 'Verify';     ValueKind = 'None' }
    '--public'      = @{ Parameter = 'RepoPublic'; ValueKind = 'None' }
    '--yes'         = @{ Parameter = 'Yes';        ValueKind = 'None' }
    '--allow-secrets' = @{ Parameter = 'AllowSecrets'; ValueKind = 'None' }
    '--auto-branch' = @{ Parameter = 'AutoBranch'; ValueKind = 'None' }
    '--auto-type'   = @{ Parameter = 'AutoType';   ValueKind = 'None' }
    '--auto-message' = @{ Parameter = 'AutoMessage'; ValueKind = 'None' }
    '--no-push'     = @{ Parameter = 'NoPush';     ValueKind = 'None' }
    '--keep'        = @{ Parameter = 'KeepBranch'; ValueKind = 'None' }
    '--skip-checks' = @{ Parameter = 'SkipChecks'; ValueKind = 'None' }
    '--allow-large' = @{ Parameter = 'AllowLarge'; ValueKind = 'None' }
    '--edit'        = @{ Parameter = 'Edit';       ValueKind = 'None' }
    '--merge-method' = @{ Parameter = 'MergeMethod'; ValueKind = 'Single' }
    '--squash'      = @{ Parameter = 'MergeMethod'; ValueKind = 'None'; Value = 'squash' }
    '--rebase'      = @{ Parameter = 'MergeMethod'; ValueKind = 'None'; Value = 'rebase' }
    '--merge'       = @{ Parameter = 'MergeMethod'; ValueKind = 'None'; Value = 'merge' }
    '--action'      = @{ Parameter = 'Action';     ValueKind = 'Single' }
    '--values'      = @{ Parameter = 'Values';     ValueKind = 'List' }
    '--apply'       = @{ Parameter = 'Apply';      ValueKind = 'None' }
    '--dry-run'     = @{ Parameter = 'DryRun';     ValueKind = 'None' }
    '--explain'     = @{ Parameter = 'Explain';    ValueKind = 'None' }
    '--explain-points' = @{ Parameter = 'Explain'; ValueKind = 'None' }
    '--recalc'      = @{ Parameter = 'Recalc';     ValueKind = 'None' }
    '--verbose-log' = @{ Parameter = 'VerboseLog'; ValueKind = 'None' }
    '--json'        = @{ Parameter = 'Json';       ValueKind = 'None' }
    '--compact'     = @{ Parameter = 'Compact';    ValueKind = 'None' }
    '--cache-ttl'   = @{ Parameter = 'CacheTtl';   ValueKind = 'Single' }
    '--ref'         = @{ Parameter = 'Ref';         ValueKind = 'Single' }
    '--inputs'      = @{ Parameter = 'Inputs';      ValueKind = 'List' }
    '--method'      = @{ Parameter = 'Method';      ValueKind = 'Single' }
    '--body'        = @{ Parameter = 'Body';        ValueKind = 'Single' }
    '--org'         = @{ Parameter = 'Org';         ValueKind = 'Single' }
    '--owner'       = @{ Parameter = 'Owner';       ValueKind = 'Single' }
    '--color'       = @{ Parameter = 'Color';       ValueKind = 'Single' }
    '--description' = @{ Parameter = 'Description'; ValueKind = 'Single' }
    '--title'       = @{ Parameter = 'Title';       ValueKind = 'Single' }
    '--notes'       = @{ Parameter = 'Notes';       ValueKind = 'Single' }
    '--value'       = @{ Parameter = 'Value';       ValueKind = 'Single' }
    '--checks'      = @{ Parameter = 'Checks';      ValueKind = 'None' }
    '--prerelease'  = @{ Parameter = 'Prerelease';  ValueKind = 'None' }
    '--due-on'      = @{ Parameter = 'DueOn';       ValueKind = 'Single' }
    '--new-name'    = @{ Parameter = 'NewName';     ValueKind = 'Single' }
}

$COMMIT_TYPE_SHORTCUTS = [ordered]@{
    'f'  = 'feat'
    'fx' = 'fix'
    'ch' = 'chore'
    'd'  = 'docs'
    't'  = 'test'
    'rf' = 'refactor'
    'pf' = 'perf'
    's'  = 'style'
    'b'  = 'build'
    'ci' = 'ci'
    'rl' = 'revert'
}

$COMMIT_SCOPE_SHORTCUTS = [ordered]@{
    'u'  = 'ui'
    'd'  = 'data'
    'p'  = 'pipeline'
    'lg' = 'logic'
    's'  = 'server'
    'b'  = 'build'
    'dp' = 'deps'
    'tl' = 'tooling'
    'ic' = 'icons'
    'ci' = 'ci'
}

$CONVENTIONAL_COMMIT_TYPES = @('build', 'chore', 'ci', 'docs', 'feat', 'fix', 'perf', 'refactor', 'revert', 'style', 'test')
$CONVENTIONAL_SUBJECT_PATTERN = '^(?<type>[A-Za-z][A-Za-z0-9]*)(?<scope>\([^)]*\))?(?<breaking>!)?\s*:\s+(?<subject>\S.*)$'
$COMMIT_SCOPE_PATTERN = '^[a-z0-9][a-z0-9._/-]*$'

$GIT_FAILURE_PATTERNS = @(
    @{
        Pattern = 'CONFLICT|Automatic merge failed|unmerged|would be overwritten by (checkout|merge)|needs merge'
        Summary = 'Merge conflict or conflicting local changes'
        Hint    = 'Resolve, commit, or stash the conflicting files (git status), then run the tool again.'
    }
    @{
        Pattern = 'Authentication failed|could not read Username|terminal prompts disabled|Permission denied \(publickey\)|invalid credentials|\b403\b'
        Summary = 'Git authentication failed'
        Hint    = 'Sign in with Git Credential Manager or an SSH key that has write access to this repository.'
    }
    @{
        Pattern = 'stale info'
        Summary = 'The remote branch changed since your last fetch, so --force-with-lease refused to overwrite it'
        Hint    = 'Run "git fetch", review the new remote commits, then retry.'
    }
    @{
        Pattern = 'non-fast-forward|fetch first|\[rejected\]|Updates were rejected'
        Summary = 'The remote branch contains commits that are not in your local branch'
        Hint    = 'Run "git pull --rebase", then retry. Use -Force only when overwriting the remote branch is intended.'
    }
    @{
        Pattern = 'protected branch|GH006|GH013'
        Summary = 'The remote branch is protected'
        Hint    = 'Push to a different branch with -Branch and open a pull request with -Pr.'
    }
    @{
        Pattern = 'Could not resolve host|Failed to connect|timed out|Connection (refused|reset)|unable to access|Operation too slow|RPC failed|Network is unreachable'
        Summary = 'Network failure or timeout while contacting the remote'
        Hint    = 'Check the network connection, proxy, and VPN, then retry.'
    }
    @{
        Pattern = 'does not appear to be a git repository|No such remote|Could not read from remote repository|repository not found'
        Summary = 'The remote is missing or unreachable'
        Hint    = 'Check the remote URL with "git remote -v" and confirm the repository exists and you have access.'
    }
    @{
        Pattern = 'Author identity unknown|unable to auto-detect email|empty ident name'
        Summary = 'Git user identity is not configured'
        Hint    = 'Run: git config --global user.name "your-username"; git config --global user.email "your-username@users.noreply.github.com"'
    }
    @{
        Pattern = 'hook (declined|failed)|pre-commit|commit-msg'
        Summary = 'A Git hook rejected the operation'
        Hint    = 'Fix the problem reported by the hook output above, then retry.'
    }
    @{
        Pattern = "pathspec '.*' did not match|did not match any files"
        Summary = 'A path or branch name did not match anything'
        Hint    = 'Check the spelling and that the path exists relative to the current directory.'
    }
)

# ---- module: 02-logging.ps1 ----
# ----------------------------------------------------------------------------
# Logging
# ----------------------------------------------------------------------------
# Every PAT the tool resolves is registered here and masked before it reaches the console,
# so a stray debug line can never print a token.
$script:RedactSecrets = [System.Collections.Generic.List[string]]::new()

# The PAT handed to git for one run, and whether the session had one of its own before.
$script:GhTokenTouched = $false
$script:PreviousGhToken = $null
$script:GhStructuredOutput = $null
$script:GhStructuredWarnings = [System.Collections.Generic.List[string]]::new()
$script:GhStructuredDryRun = [System.Collections.Generic.List[string]]::new()

function Protect-SecretText {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return $Text }
    $protected = $Text
    foreach ($secret in @($script:RedactSecrets)) {
        if ($secret) { $protected = $protected.Replace($secret, '***') }
    }
    return $protected
}

function Write-LogMessage {
    param(
        [Parameter(Mandatory)][ValidateSet('INFO', 'SUCCESS', 'WARN', 'ERROR', 'DEBUG', 'DRYRUN')][string]$Level,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text
    )
    if ($Level -eq 'DEBUG' -and -not $script:IsVerboseLoggingEnabled) { return }
    if ($script:GhStructuredOutput) {
        if ($Level -eq 'WARN') { $script:GhStructuredWarnings.Add((Protect-SecretText -Text $Text)) }
        elseif ($Level -eq 'DRYRUN') { $script:GhStructuredDryRun.Add((Protect-SecretText -Text $Text)) }
        return
    }

    $tag = ('[{0}]' -f $Level).PadRight($LOG_TAG_WIDTH)
    Write-Host $tag -ForegroundColor $LOG_LEVEL_COLORS[$Level] -NoNewline
    Write-Host (Protect-SecretText -Text $Text)
}

function Write-LogInfo    { param([string]$Text) Write-LogMessage -Level 'INFO' -Text $Text }
function Write-LogSuccess { param([string]$Text) Write-LogMessage -Level 'SUCCESS' -Text $Text }
function Write-LogWarning { param([string]$Text) Write-LogMessage -Level 'WARN' -Text $Text }
function Write-LogError   { param([string]$Text) Write-LogMessage -Level 'ERROR' -Text $Text }
function Write-LogDebug   { param([string]$Text) Write-LogMessage -Level 'DEBUG' -Text $Text }
function Write-LogDryRun  { param([string]$Text) Write-LogMessage -Level 'DRYRUN' -Text $Text }

function Write-TreeLine {
    param(
        [Parameter(Mandatory)][string]$Text,
        [Parameter(Mandatory)][bool]$IsLast,
        [string]$Color = 'Gray'
    )
    if ($script:GhStructuredOutput) { return }
    $connector = if ($IsLast) { $GLYPH_LAST } else { $GLYPH_BRANCH }
    Write-Host ($TREE_INDENT + $connector + ' ') -ForegroundColor DarkGray -NoNewline
    Write-Host (Protect-SecretText -Text $Text) -ForegroundColor $Color
}

function Write-SectionTitle {
    param([Parameter(Mandatory)][string]$Title)
    if ($script:GhStructuredOutput) { return }
    $rule = $GLYPH_RULE * 3
    Write-Host "$rule $Title $rule" -ForegroundColor Cyan
}

function New-ToolException {
    param(
        [Parameter(Mandatory)][string]$Message,
        [string]$Hint = '',
        [string[]]$Details = @()
    )
    $exception = [System.InvalidOperationException]::new($Message)
    $exception.Data['Hint'] = $Hint
    $exception.Data['Details'] = [string[]]$Details
    return $exception
}

function Write-ToolFailure {
    param([Parameter(Mandatory)][System.Management.Automation.ErrorRecord]$ErrorRecord)

    $exception = $ErrorRecord.Exception
    $script:GhLastError = $exception.Message
    if ($exception.Data['Hint']) { $script:GhLastErrorHint = [string]$exception.Data['Hint'] }
    Write-LogError $exception.Message

    $rows = [System.Collections.Generic.List[string]]::new()
    $hint = $exception.Data['Hint']
    if ($hint) { $rows.Add("Hint: $hint") }
    foreach ($detail in @($exception.Data['Details'])) {
        if ($detail) { $rows.Add([string]$detail) }
    }
    for ($index = 0; $index -lt $rows.Count; $index++) {
        Write-TreeLine -Text $rows[$index] -IsLast ($index -eq $rows.Count - 1) -Color Yellow
    }
    Write-LogDebug $ErrorRecord.ScriptStackTrace
}

# ---- module: 03-bootstrap.ps1 ----
# ----------------------------------------------------------------------------
# Bootstrap: argument translation, execution policy, elevation
# ----------------------------------------------------------------------------
function Test-IsWindowsPlatform {
    return [System.Environment]::OSVersion.Platform -eq [System.PlatformID]::Win32NT
}

function Test-IsElevatedSession {
    if (-not (Test-IsWindowsPlatform)) { return $true }
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-CurrentShellPath {
    return (Get-Process -Id $PID).Path
}

function ConvertTo-SingleQuotedLiteral {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)
    $quoteCharacters = "(['\u2018\u2019\u201A\u201B])"
    $escaped = [regex]::Replace($Text, $quoteCharacters, '$1$1')
    return "'" + $escaped + "'"
}

function ConvertTo-RelaunchCommand {
    param(
        [Parameter(Mandatory)][string]$ScriptPath,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Parameters
    )
    $segments = [System.Collections.Generic.List[string]]::new()
    $segments.Add('& ' + (ConvertTo-SingleQuotedLiteral $ScriptPath))

    foreach ($name in $Parameters.Keys) {
        $value = $Parameters[$name]
        if ($value -is [System.Management.Automation.SwitchParameter]) {
            if ($value.IsPresent) { $segments.Add("-$name") }
            continue
        }
        $quotedValues = @($value) | ForEach-Object { ConvertTo-SingleQuotedLiteral ([string]$_) }
        $segments.Add("-$name")
        $segments.Add($quotedValues -join ',')
    }
    $segments.Add('-BootstrapCompleted')
    $segments.Add('; exit $LASTEXITCODE')
    return $segments -join ' '
}

function ConvertTo-EncodedCommand {
    param([Parameter(Mandatory)][string]$CommandText)
    return [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($CommandText))
}

function Select-ForwardableParameters {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters)
    $forwardable = @{}
    foreach ($name in $BoundParameters.Keys) {
        if ($name -in @('RemainingArguments', 'BootstrapCompleted')) { continue }
        $forwardable[$name] = $BoundParameters[$name]
    }
    return $forwardable
}

function Split-GnuOptionToken {
    param([Parameter(Mandatory)][string]$Token)
    $separatorIndex = $Token.IndexOf('=')
    if ($Token.StartsWith('--') -and $separatorIndex -gt 2) {
        return @{ Name = $Token.Substring(0, $separatorIndex); InlineValue = $Token.Substring($separatorIndex + 1) }
    }
    return @{ Name = $Token; InlineValue = $null }
}

function Convert-GnuArgumentsToParameters {
    param([Parameter(Mandatory)][string[]]$Tokens)

    $parameters = @{}
    $index = 0
    while ($index -lt $Tokens.Count) {
        $split = Split-GnuOptionToken -Token $Tokens[$index]
        $option = $GNU_OPTION_TABLE[$split.Name]
        if ($null -eq $option) {
            $validOptions = ($GNU_OPTION_TABLE.Keys | Sort-Object) -join ' '
            throw (New-ToolException -Message "Unrecognized argument '$($Tokens[$index])'." -Hint "Valid long options: $validOptions. A bare value here means the previous flag only took one value; use --paths for several paths.")
        }
        $index++

        if ($option.ValueKind -eq 'None') {
            $parameters[$option.Parameter] = if ($option.ContainsKey('Value')) { $option.Value } else { $true }
            continue
        }

        $values = [System.Collections.Generic.List[string]]::new()
        if ($null -ne $split.InlineValue) { $values.Add($split.InlineValue) }
        $canTakeMore = $option.ValueKind -eq 'List' -or $values.Count -eq 0
        while ($canTakeMore -and $index -lt $Tokens.Count -and -not $Tokens[$index].StartsWith('--')) {
            $values.Add($Tokens[$index])
            $index++
            $canTakeMore = $option.ValueKind -eq 'List'
        }
        if ($values.Count -eq 0) {
            throw (New-ToolException -Message "Option '$($split.Name)' requires a value.")
        }
        $parameters[$option.Parameter] = if ($option.ValueKind -eq 'List') { [string[]]$values } else { $values[0] }
    }
    return $parameters
}

function Invoke-GnuArgumentTranslation {
    param(
        [Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters,
        [Parameter(Mandatory)][string[]]$Tokens
    )
    if ([string]::IsNullOrEmpty($script:ToolEntryPath)) {
        throw (New-ToolException -Message 'GNU-style options need the script to run from a file.' -Hint 'Use PowerShell-style parameters such as -Message and -Pr.')
    }
    $forwarded = Select-ForwardableParameters -BoundParameters $BoundParameters
    $verbEntry = Find-ShortcutEntry -Token $Tokens[0]
    $translated = if ($verbEntry) {
        Convert-ShortcutToParameters -Entry $verbEntry -Tokens @($Tokens | Select-Object -Skip 1)
    }
    else {
        Convert-GnuArgumentsToParameters -Tokens $Tokens
    }
    foreach ($name in $translated.Keys) { $forwarded[$name] = $translated[$name] }
    Resolve-ForwardedConflicts -Parameters $forwarded

    & $script:ToolEntryPath @forwarded
    exit $LASTEXITCODE
}

function Test-ExecutionPolicyBlocksScripts {
    return (Get-ExecutionPolicy) -in @('Restricted', 'AllSigned')
}

function Unblock-ScriptFile {
    if (-not (Test-IsWindowsPlatform)) { return }
    $zoneStream = Get-Item -LiteralPath $script:ToolEntryPath -Stream 'Zone.Identifier' -ErrorAction SilentlyContinue
    if ($zoneStream) { Unblock-File -LiteralPath $script:ToolEntryPath }
}

function Restart-SelfWithBypassPolicy {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters)
    $parameters = Select-ForwardableParameters -BoundParameters $BoundParameters
    $commandText = ConvertTo-RelaunchCommand -ScriptPath $script:ToolEntryPath -Parameters $parameters

    Write-LogWarning 'Execution policy blocks scripts. Relaunching with a process-scoped Bypass policy.'
    & (Get-CurrentShellPath) -NoProfile -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand (ConvertTo-EncodedCommand $commandText)
    exit $LASTEXITCODE
}

function Test-GitDirectoryIsReadOnlyForCurrentUser {
    # git writes to stderr when the folder is not a repository, and under the script-wide
    # EAP=Stop that stderr record terminates the run before the banner prints. Stand the
    # preference down around this one probe, exactly as Invoke-GitCommand does.
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { $gitDirectory = & git rev-parse --absolute-git-dir 2>$null }
    finally { $ErrorActionPreference = $previousPreference }
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($gitDirectory)) { return $false }

    $probePath = Join-Path $gitDirectory ".$TOOL_NAME-write-probe-$PID"
    try {
        [System.IO.File]::WriteAllText($probePath, '')
        Remove-Item -LiteralPath $probePath -Force
        return $false
    }
    catch [System.UnauthorizedAccessException] {
        return $true
    }
    catch {
        Write-LogDebug "Write probe inconclusive: $($_.Exception.Message)"
        return $false
    }
}

function Test-ElevationRequired {
    if (-not (Test-IsWindowsPlatform)) { return $false }
    if (Test-IsElevatedSession) { return $false }
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return $false }
    return Test-GitDirectoryIsReadOnlyForCurrentUser
}

function Restart-SelfElevated {
    param([Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters)
    $parameters = Select-ForwardableParameters -BoundParameters $BoundParameters
    $commandText = ConvertTo-RelaunchCommand -ScriptPath $script:ToolEntryPath -Parameters $parameters
    $shellArguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-OutputFormat', 'Text', '-EncodedCommand', (ConvertTo-EncodedCommand $commandText))

    Write-LogWarning 'The .git directory is not writable for this user. Relaunching elevated in a new window.'
    try {
        Start-Process -FilePath (Get-CurrentShellPath) -ArgumentList $shellArguments -Verb RunAs -WorkingDirectory (Get-Location).ProviderPath | Out-Null
    }
    catch {
        throw (New-ToolException -Message 'Elevation was cancelled or denied.' -Hint 'Fix the permissions on the .git directory or start the terminal as Administrator.' -Details @($_.Exception.Message))
    }
    exit 0
}

function Invoke-Bootstrap {
    param(
        [Parameter(Mandatory)][System.Collections.IDictionary]$BoundParameters,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$UnrecognizedTokens,
        [Parameter(Mandatory)][bool]$IsBootstrapCompleted
    )
    if ($UnrecognizedTokens.Count -gt 0) {
        Invoke-GnuArgumentTranslation -BoundParameters $BoundParameters -Tokens $UnrecognizedTokens
    }
    if ($IsBootstrapCompleted -or [string]::IsNullOrEmpty($script:ToolEntryPath)) { return }

    if (Test-ExecutionPolicyBlocksScripts) { Restart-SelfWithBypassPolicy -BoundParameters $BoundParameters }
    Unblock-ScriptFile
    if (Test-ElevationRequired) { Restart-SelfElevated -BoundParameters $BoundParameters }
}

# ---- module: 04-shortcuts.ps1 ----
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

# ---- module: 05-run-and-validation.ps1 ----
# ----------------------------------------------------------------------------
# Headline: the whole run in five lines
# ----------------------------------------------------------------------------
function Invoke-GitHubTool {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $script:GhCacheTtl = if ($Options.CacheTtl) { [int]$Options.CacheTtl } else { 0 }
    try {
        $Report.CurrentStep = 'Validate options'
        Resolve-AutomaticMessage -Options $Options
        Confirm-OptionsAreConsistent -Options $Options
        $Report.CurrentStep = 'Compose commit subject'
        Set-ConventionalCommitMessage -Options $Options
        if ($Options.Action) {
            Invoke-QuickWorkflow -Options $Options -Report $Report
        }
        elseif (Test-AnyAccountActionRequested -Options $Options) {
            # Account management runs outside any repository: it only touches gh-accounts.json.
            Invoke-AccountWorkflow -Options $Options -Report $Report
        }
        elseif (-not [string]::IsNullOrWhiteSpace([string]$Options.RepoCreate)) {
            # Repository creation needs an account token but no pushed history.
            Invoke-RepoCreateWorkflow -Options $Options -Report $Report
        }
        else {
            $context = New-ToolContext -Options $Options -Report $Report
            if ($Options.Status) { Show-RepositoryStatus -Context $context }
            elseif (Test-AnyInspectActionRequested -Options $Options) { Invoke-InspectWorkflow -Context $context }
            elseif (Test-AnyReviewActionRequested -Options $Options) { Invoke-ReviewWorkflow -Context $context }
            else { Invoke-ChangeWorkflow -Context $context }
        }
    }
    catch {
        $Report.ExitCode = 1
        Write-ToolFailure -ErrorRecord $_
        Add-ReportStep -Report $Report -Name $Report.CurrentStep -Outcome 'Failed' -Detail $_.Exception.Message
    }
    finally {
        $stopwatch.Stop()
    }
    Write-ExecutionSummary -Report $Report -Options $Options -Elapsed $stopwatch.Elapsed
}

function Invoke-ChangeWorkflow {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options

    if ($options.Branch) { Invoke-BranchSwitch -Context $Context }
    if ($options.All -or $options.Path.Count -gt 0) { Invoke-Staging -Context $Context }
    if ($options.Message -or $options.Amend) { Invoke-Commit -Context $Context }
    if (Test-ShouldPushBranch -Options $options) { Invoke-BranchPush -Context $Context }
    if ($options.Tag) {
        Invoke-TagCreation -Context $Context
        Invoke-TagPush -Context $Context
    }
    if ($options.Pr) { Invoke-PullRequestCreation -Context $Context }
    if ($options.Issue) { Invoke-IssueCreation -Context $Context }
    if ($options.Release) { Invoke-ReleaseCreation -Context $Context }
}

# Repository creation runs outside the commit workflow: it needs an identity and a token,
# but no pushed history, and it must work before the local repository has a remote.
function Invoke-RepoCreateWorkflow {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )

    Enter-Step -Report $Report -Name 'Validate environment'
    Initialize-ProcessSettings
    Confirm-GitIsInstalled

    $insideWorkTree = Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree')
    $root = if ($insideWorkTree -eq 'true') { Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel') } else { $null }
    $searchRoot = if ($root) { $root } else { (Get-Location).ProviderPath }

    $auth = Resolve-RunAuthentication -Repository ([pscustomobject]@{ Root = $searchRoot }) -RequestedAccount $Options.Account -IsDryRun ([bool]$Options.DryRun)
    $token = if ($auth) {
        [pscustomobject]@{ Value = $auth.Value; Source = $auth.Source; Kind = $auth.Kind }
    }
    else { $null }

    # Same session export as the main workflow, so a later push can use the same identity.
    if ($token -and $token.Kind -eq 'account') {
        $script:PreviousGhToken = $env:GH_TOKEN
        $script:GhTokenTouched = $true
        $env:GH_TOKEN = $token.Value
    }

    $context = [pscustomobject]@{
        Options    = $Options
        Repository = [pscustomobject]@{ Root = $root }
        Token      = $token
        Account    = if ($auth) { $auth.Account } else { $null }
        Report     = $Report
    }

    if ((Test-GitHubApiRequired -Options $Options) -and -not $Options.DryRun) { Confirm-TokenIsAccepted -Context $context }

    $visibility = if ($Options.RepoPublic) { 'public' } else { 'private' }
    $tokenSource = if ($token) { $token.Source } else { 'no token (dry run)' }
    Write-StepResult -Report $Report -Name 'Validate environment' -Outcome 'Success' -Detail "$($Options.RepoCreate) will be $visibility, as $tokenSource"

    Enter-Step -Report $Report -Name 'Create repository'
    $body = @{
        name      = $Options.RepoCreate
        private   = (-not $Options.RepoPublic)
        auto_init = $false
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$Options.RepoDescription)) {
        $body.description = [string]$Options.RepoDescription
    }
    $created = Invoke-GitHubMutation -Context $context -Method 'Post' -Endpoint 'user/repos' -Body $body -Operation 'Creating the repository'

    $cloneUrl = $null
    $detail = [string]$Options.RepoCreate
    if ($created) {
        $cloneUrl = [string](Get-OptionalProperty -InputObject $created -Name 'clone_url')
        $htmlUrl = [string](Get-OptionalProperty -InputObject $created -Name 'html_url')
        $detail = [string](Get-OptionalProperty -InputObject $created -Name 'full_name')
        if ($htmlUrl) { Add-ReportLink -Report $Report -Label 'repository' -Url $htmlUrl }
    }
    elseif ($context.Account) {
        # Dry run: the POST was printed, not sent. The stored login still gives a preview URL.
        $login = [string](Get-OptionalProperty -InputObject $context.Account -Name 'login')
        if ($login) { $cloneUrl = "https://github.com/$login/$($Options.RepoCreate).git" }
    }
    Complete-Step -Context $context -Name 'Create repository' -Detail $detail

    if (-not $cloneUrl) {
        Write-LogWarning 'The repository URL is unknown, so origin was not configured.'
        return
    }
    if (-not $root) {
        Write-LogInfo "Not inside a Git working tree. Clone it with: git clone $cloneUrl"
        return
    }

    Enter-Step -Report $Report -Name 'Configure origin'
    $existingUrl = Get-GitOutputOrNull -Arguments @('config', '--get', 'remote.origin.url') -WorkingDirectory $root
    if ($existingUrl) {
        Write-StepResult -Report $Report -Name 'Configure origin' -Outcome 'Skipped' -Detail "origin already points at $existingUrl"
        return
    }
    Invoke-GitMutation -Context $context -Arguments @('remote', 'add', $DEFAULT_REMOTE_NAME, $cloneUrl) -Operation 'Adding the origin remote' | Out-Null
    Complete-Step -Context $context -Name 'Configure origin' -Detail "origin -> $cloneUrl"
}

# ----------------------------------------------------------------------------
# Option validation
# ----------------------------------------------------------------------------
function Test-AnyWorkflowActionRequested {
    param([Parameter(Mandatory)]$Options)
    return [bool]($Options.Message -or $Options.All -or $Options.Path.Count -gt 0 -or $Options.Branch -or
        $Options.Force -or $Options.Pr -or $Options.Issue -or $Options.Tag -or $Options.Release)
}

function Test-AnyInspectActionRequested {
    param([Parameter(Mandatory)]$Options)
    # -Path is not an action on its own: without -Message it still belongs to the commit
    # workflow's staging rules, and the workflow violations explain that far better.
    return [bool](
        $Options.Sync -or $Options.Checkout -or $Options.Switch -or $Options.Log -or
        $Options.Diff -or $Options.Show -or $Options.CheckIgnore -or $Options.Restore -or
        ($Options.Grep -and -not $Options.Log)
    )
}

function Get-InspectViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()

    $verbs = [System.Collections.Generic.List[string]]::new()
    if ($Options.Checkout) { $verbs.Add('-Checkout') }
    if ($Options.Switch) { $verbs.Add('-Switch') }
    if ($Options.Sync) { $verbs.Add('-Sync') }
    if ($Options.Log) { $verbs.Add('-Log') }
    if ($Options.Diff) { $verbs.Add('-Diff') }
    if ($Options.Show) { $verbs.Add('-Show') }
    if ($Options.CheckIgnore) { $verbs.Add('-CheckIgnore') }
    if ($Options.Restore) { $verbs.Add('-Restore') }
    if ($Options.Grep -and -not $Options.Log) { $verbs.Add('-Grep') }

    if ($verbs.Count -ne 1) {
        $found = if ($verbs.Count -eq 0) { 'none' } else { $verbs -join ', ' }
        $violations.Add("Inspection runs one action at a time; got $found. Choose one of -Checkout, -Switch, -Sync, -Log, -Diff, -Show, -Grep, -CheckIgnore, -Restore.")
        return $violations
    }

    if ($Options.Count -ne 15 -and -not $Options.Log) { $violations.Add('-Count applies to -Log only.') }
    if ($Options.Staged -and -not ($Options.Diff -or $Options.Restore)) { $violations.Add('-Staged requires -Diff (staged changes) or -Restore (unstage).') }
    if ($Options.Stat -and -not ($Options.Diff -or $Options.Show)) { $violations.Add('-Stat requires -Diff or -Show.') }
    if ($Options.Between -and -not $Options.Diff) { $violations.Add('-Between requires -Diff.') }
    if ($Options.Restore -and -not $Options.Staged -and -not $Options.Force) {
        $violations.Add('-Restore throws away uncommitted changes, so it needs -Force to confirm. For the safe version add -Staged to unstage instead.')
    }
    if ($Options.Restore -and $Options.Path.Count -eq 0) { $violations.Add('-Restore needs -Path with the files to restore.') }
    if ($Options.Path.Count -gt 0 -and -not ($Options.Restore -or $Options.Diff -or $Options.Log -or $Options.Grep)) {
        $violations.Add('-Path filters -Diff, -Log, and -Grep, or lists the -Restore targets.')
    }
    foreach ($name in @('Message', 'Type', 'Scope', 'All', 'Branch', 'Pr', 'PrTitle', 'PrBody', 'Draft',
            'AutoMerge', 'Issue', 'IssueTitle', 'IssueBody', 'Tag', 'Release')) {
        if ($Options.$name) {
            $violations.Add("-$name belongs to the commit and pull-request workflow and cannot be combined with an inspection action.")
        }
    }
    return $violations
}

function Test-ShouldPushBranch {
    param([Parameter(Mandatory)]$Options)
    if ($Options.NoPush) { return $false }
    return [bool]($Options.Message -or $Options.All -or $Options.Path.Count -gt 0 -or $Options.Branch -or $Options.Force -or $Options.Pr)
}

function Test-GitHubApiRequired {
    param([Parameter(Mandatory)]$Options)
    return [bool]($Options.Status -or $Options.Pr -or $Options.Issue -or $Options.Release -or
        $Options.RepoCreate -or (Test-AnyReviewActionRequested -Options $Options) -or
        (Test-QuickActionNeedsApi -Options $Options))
}

function Test-AnyReviewActionRequested {
    param([Parameter(Mandatory)]$Options)
    return [bool]($Options.PrStatus -or $Options.Checks -or $Options.Watch -or $Options.Base -or $Options.UpdateBranch)
}

function Get-ReviewViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()

    $verbs = [System.Collections.Generic.List[string]]::new()
    if ($Options.PrStatus) { $verbs.Add('-PrStatus') }
    if ($Options.Checks) { $verbs.Add('-Checks') }
    if ($Options.Watch -and -not $Options.Checks) { $verbs.Add('-Watch') }
    if ($Options.Base) { $verbs.Add('-Base') }
    if ($Options.UpdateBranch) { $verbs.Add('-UpdateBranch') }

    if ($verbs.Count -ne 1) {
        $found = if ($verbs.Count -eq 0) { 'none' } else { $verbs -join ', ' }
        $violations.Add("Pull request review runs one action at a time; got $found. Choose one of -PrStatus, -Checks, -Watch, -Base, -UpdateBranch.")
        return $violations
    }

    if ($Options.Timeout -ne 900 -and -not $Options.Watch) { $violations.Add('-Timeout applies to -Watch only.') }
    if ($Options.Base -and $Options.PrNumber -lt 1) {
        $violations.Add('-Base needs -PrNumber, because the pull request to re-target must be explicit.')
    }
    # Commit-workflow flags cannot reach this point: they live in other parameter sets, so
    # PowerShell itself rejects the combination before validation runs.
    return $violations
}

function Test-AnyAccountActionRequested {
    param([Parameter(Mandatory)]$Options)
    return [bool]($Options.Accounts -or $Options.SetActive -or $Options.TokenFor -or
        $Options.AddAccount -or $Options.RemoveAccount -or $Options.Rename -or $Options.Verify)
}

function Get-AccountViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()

    $actions = [System.Collections.Generic.List[string]]::new()
    if ($Options.SetActive) { $actions.Add('-SetActive') }
    if ($Options.TokenFor) { $actions.Add('-TokenFor') }
    if ($Options.AddAccount) { $actions.Add('-AddAccount') }
    if ($Options.RemoveAccount) { $actions.Add('-RemoveAccount') }
    if ($Options.Rename) { $actions.Add('-rename') }
    if ($Options.Verify) { $actions.Add('-Verify') }

    # Account verbs run the account workflow on their own; -Accounts is only the list verb.
    if ($actions.Count -gt 1) {
        $violations.Add("Account actions run one at a time; got $($actions -join ', '). Choose one of -SetActive, -TokenFor, -AddAccount, -RemoveAccount, -rename, -Verify.")
    }
    # -Account is the identity of a repository run. Renaming is the one account action that
    # can need it, because a rename has to name the entry it starts from.
    if ($Options.Account -and -not $Options.Rename) {
        $violations.Add("-Account names the identity for a repository run; the account actions take their id as their own value: -TokenFor <id>, -SetActive <id>, -RemoveAccount <id>, -rename <old>=<new>.")
    }
    return $violations
}

function Get-OptionViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()

    if ($Options.Action) {
        foreach ($item in (Get-QuickViolations -Options $Options)) { $violations.Add($item) }
        return $violations
    }

    # Account actions run instead of the repository workflow and need no repository, so they
    # get their own rule set and return early.
    if (Test-AnyAccountActionRequested -Options $Options) {
        foreach ($item in (Get-AccountViolations -Options $Options)) { $violations.Add($item) }
        return $violations
    }

    # Repository creation is its own action: it needs a name, not the commit workflow.
    if (-not [string]::IsNullOrWhiteSpace([string]$Options.RepoCreate)) {
        if ($Options.RepoCreate -notmatch '^[A-Za-z0-9._-]{1,100}$') {
            $violations.Add('-RepoCreate takes a repository name of up to 100 characters: letters, digits, ".", "_", and "-".')
        }
        if ($Options.RepoDescription -and $Options.RepoDescription.Length -gt 350) {
            $violations.Add('-RepoDescription is limited to 350 characters (the GitHub limit).')
        }
        return $violations
    }

    # Inspection actions are read-only and share no validation with the commit
    # workflow, so they get their own rule set and return early.
    if (-not $Options.Status -and (Test-AnyInspectActionRequested -Options $Options)) {
        foreach ($item in (Get-InspectViolations -Options $Options)) { $violations.Add($item) }
        return $violations
    }

    if (-not $Options.Status -and (Test-AnyReviewActionRequested -Options $Options)) {
        foreach ($item in (Get-ReviewViolations -Options $Options)) { $violations.Add($item) }
        return $violations
    }

    $stagesFiles = $Options.All -or $Options.Path.Count -gt 0

    if (-not $Options.Status -and -not (Test-AnyWorkflowActionRequested -Options $Options)) {
        $violations.Add('No action requested. Pass at least one of -Message, -Branch, -Pr, -Issue, -Tag, -Release, -Force, -Status, -Accounts, -RepoCreate.')
    }
    if ($Options.All -and $Options.Path.Count -gt 0) { $violations.Add('-All and -Path cannot be combined. Choose one.') }
    if ($stagesFiles -and -not $Options.Message -and -not $Options.Amend) { $violations.Add('-All and -Path stage files, which requires -Message.') }
    if ($Options.Message -and [string]::IsNullOrWhiteSpace($Options.Message)) {
        $violations.Add('-Message cannot be blank.')
    }
    if (($Options.PrTitle -or $Options.PrBody -or $Options.Draft) -and -not $Options.Pr) { $violations.Add('-PrTitle, -PrBody, and -Draft require -Pr.') }
    if (($Options.IssueTitle -or $Options.IssueBody) -and -not $Options.Issue) { $violations.Add('-IssueTitle and -IssueBody require -Issue.') }
    if ($Options.Issue -and [string]::IsNullOrWhiteSpace($Options.IssueTitle)) { $violations.Add('-Issue requires -IssueTitle.') }
    if ($Options.Release -and -not $Options.Tag) { $violations.Add('-Release requires -Tag.') }
    if (($Options.Type -or $Options.Scope) -and -not $Options.Message) { $violations.Add('-Type and -Scope compose the commit subject, which requires -Message.') }
    if ($Options.NoPush -and ($Options.Pr -or $Options.Force)) { $violations.Add('-NoPush keeps the commit local, so it cannot be combined with -Pr or -Force.') }
    if ($Options.AutoMerge -and -not $Options.Pr) { $violations.Add('-AutoMerge requires -Pr.') }
    if ($Options.AutoMerge -and $Options.Draft) { $violations.Add('-AutoMerge cannot be combined with -Draft.') }
    if ($Options.From -and -not $Options.Branch) { $violations.Add('-From sets the base of a new branch, which requires -Branch.') }
    if ($Options.Amend -and -not $Options.Message -and -not $stagesFiles) {
        $violations.Add('-Amend rewrites the last commit, so it needs -Message or files to fold in (-All or -Path).')
    }
    foreach ($check in @(
        @{ Value = $Options.Type; Resolve = 'Resolve-CommitType'; Label = 'type' }
        @{ Value = $Options.Scope; Resolve = 'Resolve-CommitScope'; Label = 'scope' }
    )) {
        if (-not $check.Value) { continue }
        try { & $check.Resolve -Value $check.Value | Out-Null }
        catch { $violations.Add("Invalid commit $($check.Label): $($_.Exception.Message)") }
    }
    return $violations
}

function Confirm-OptionsAreConsistent {
    param([Parameter(Mandatory)]$Options)
    $violations = @(Get-OptionViolations -Options $Options)
    if ($violations.Count -eq 0) { return }

    throw (New-ToolException -Message 'Invalid option combination.' -Hint 'Run "Get-Help .\gh-tool.ps1 -Examples" for usage.' -Details @($violations))
}

# ----------------------------------------------------------------------------
# Conventional commit subject
# ----------------------------------------------------------------------------
function Resolve-CommitType {
    param([Parameter(Mandatory)][string]$Value)

    $token = $Value.Trim().TrimEnd('!').Trim().ToLowerInvariant()
    if (-not $token) {
        throw (New-ToolException -Message 'The commit type is empty.' -Hint "Valid types: $($CONVENTIONAL_COMMIT_TYPES -join ', ').")
    }
    if ($CONVENTIONAL_COMMIT_TYPES -contains $token) { return $token }
    if ($COMMIT_TYPE_SHORTCUTS.Contains($token)) { return [string]$COMMIT_TYPE_SHORTCUTS[$token] }

    $candidates = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
    foreach ($key in $COMMIT_TYPE_SHORTCUTS.Keys) {
        if ($key.StartsWith($token)) { [void]$candidates.Add([string]$COMMIT_TYPE_SHORTCUTS[$key]) }
    }
    foreach ($type in $CONVENTIONAL_COMMIT_TYPES) {
        if ($type.StartsWith($token)) { [void]$candidates.Add($type) }
    }

    if ($candidates.Count -eq 1) { return @($candidates)[0] }
    $validTypes = "Valid types: $($CONVENTIONAL_COMMIT_TYPES -join ', ')."
    if ($candidates.Count -eq 0) {
        throw (New-ToolException -Message "'$Value' is not a commit type." -Hint $validTypes)
    }
    throw (New-ToolException -Message "'$Value' is an ambiguous commit type." -Hint "It matches $($candidates -join ', '). Spell it out. $validTypes")
}

function Resolve-CommitScope {
    param([Parameter(Mandatory)][string]$Value)

    $token = $Value.Trim().Trim('(', ')').Trim().ToLowerInvariant()
    if (-not $token) {
        throw (New-ToolException -Message 'The commit scope is empty.' -Hint 'Pass a scope such as u (ui) or api, or drop -Scope.')
    }
    if ($COMMIT_SCOPE_SHORTCUTS.Contains($token)) { return [string]$COMMIT_SCOPE_SHORTCUTS[$token] }
    if ($token -match $COMMIT_SCOPE_PATTERN) { return $token }
    throw (New-ToolException -Message "'$Value' is not a valid commit scope." -Hint 'Use lowercase letters, digits, dots, dashes, underscores, or slashes: ui, api/v2.')
}

function Set-ConventionalCommitMessage {
    param([Parameter(Mandatory)]$Options)
    if (-not $Options.Message -or [string]::IsNullOrWhiteSpace($Options.Message)) { return }

    $lines = $Options.Message -split "`r?`n"
    $headline = $lines[0]
    $body = if ($lines.Count -gt 1) { ($lines[1..($lines.Count - 1)]) -join "`n" } else { '' }

    $resolvedType = ''
    $resolvedScope = ''
    $isBreaking = $false
    $alreadyConventional = $false
    $subject = $headline.Trim()

    if ($headline -match $CONVENTIONAL_SUBJECT_PATTERN) {
        try {
            $resolvedType = Resolve-CommitType -Value $Matches['type']
            $alreadyConventional = $true
        }
        catch {
            $resolvedType = ''
        }
        if ($alreadyConventional) {
            if ($Matches['scope']) { $resolvedScope = Resolve-CommitScope -Value $Matches['scope'] }
            $isBreaking = [bool]$Matches['breaking']
            $subject = $Matches['subject'].Trim()
        }
    }

    if ($Options.Type) {
        $requestedType = Resolve-CommitType -Value $Options.Type
        if ($alreadyConventional -and $requestedType -ne $resolvedType) {
            throw (New-ToolException -Message "The message starts with '$resolvedType' but -Type resolves to '$requestedType'." -Hint 'Drop -Type, or change it so both agree.')
        }
        $resolvedType = $requestedType
        if ($Options.Type.Trim().EndsWith('!')) { $isBreaking = $true }
    }

    if ($Options.Scope) {
        $requestedScope = Resolve-CommitScope -Value $Options.Scope
        if ($alreadyConventional -and $resolvedScope -and $requestedScope -ne $resolvedScope) {
            throw (New-ToolException -Message "The message scope is '$resolvedScope' but -Scope resolves to '$requestedScope'." -Hint 'Drop -Scope, or change it so both agree.')
        }
        $resolvedScope = $requestedScope
    }

    if (-not $resolvedType -and $Options.AutoType) {
        $resolvedType = Get-InferredCommitType -Message $subject
        if ($resolvedType) { $subject = Remove-RedundantTypeWord -Subject $subject -Type $resolvedType }
    }

    if (-not $resolvedType) {
        if ($Options.Scope) {
            throw (New-ToolException -Message '-Scope needs a commit type.' -Hint 'Pass -Type, or start the message with a conventional prefix such as "feat: ...".')
        }
        return
    }

    $composed = $resolvedType
    if ($resolvedScope) { $composed += "($resolvedScope)" }
    if ($isBreaking) { $composed += '!' }
    $composed += ": $subject"

    $composedMessage = if ($body) { "$composed`n$body" } else { $composed }
    Write-LogDebug "Commit subject: $composed"
    $Options.Message = $composedMessage
}

# ---- module: 06-accounts.ps1 ----
# ----------------------------------------------------------------------------
# GitHub accounts: PAT storage, listing, and switching
# ----------------------------------------------------------------------------
function Get-AccountsFilePath {
    if ($script:ToolDirectoryPath) { return (Join-Path $script:ToolDirectoryPath $ACCOUNTS_FILE_NAME) }
    if ($script:ToolEntryPath) { return (Join-Path (Split-Path -Parent -LiteralPath $script:ToolEntryPath) $ACCOUNTS_FILE_NAME) }
    throw (New-ToolException -Message 'The accounts file location could not be determined.' -Hint 'Run the tool from its file: .\gh-tool.ps1 -Accounts')
}

function ConvertTo-AccountEntry {
    param([Parameter(Mandatory)]$Entry)

    $id = [string](Get-OptionalProperty -InputObject $Entry -Name 'id')
    $login = [string](Get-OptionalProperty -InputObject $Entry -Name 'login')
    if (-not $login) { $login = $id }

    # A token that cannot be decrypted here (another Windows user, another OS) is kept as
    # stored so that saving the file never destroys it.
    $storedToken = [string](Get-OptionalProperty -InputObject $Entry -Name 'token')
    $plainToken = $storedToken
    $isUnreadable = $false
    try { $plainToken = Unprotect-StoredToken -Stored $storedToken }
    catch {
        Write-LogWarning "The PAT of '$id' could not be decrypted: $($_.Exception.Message)"
        $plainToken = ''
        $isUnreadable = $true
    }
    return [pscustomobject]@{
        id       = $id
        login    = $login
        token    = $plainToken
        storedToken = if ($isUnreadable) { $storedToken } else { '' }
        gitName  = [string](Get-OptionalProperty -InputObject $Entry -Name 'gitName')
        gitEmail = [string](Get-OptionalProperty -InputObject $Entry -Name 'gitEmail')
    }
}

function Get-AccountGitIdentity {
    param([Parameter(Mandatory)]$Account)

    $login = [string](Get-OptionalProperty -InputObject $Account -Name 'login')
    if (-not $login) { $login = [string](Get-OptionalProperty -InputObject $Account -Name 'id') }
    $name = [string](Get-OptionalProperty -InputObject $Account -Name 'gitName')
    $email = [string](Get-OptionalProperty -InputObject $Account -Name 'gitEmail')
    if (-not $name) { $name = $login }
    if (-not $email) { $email = "$($login.ToLowerInvariant())@users.noreply.github.com" }
    return [pscustomobject]@{ Name = $name; Email = $email }
}

function Get-AccountsConfig {
    $path = Get-AccountsFilePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }

    try {
        $parsed = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
    }
    catch {
        throw (New-ToolException -Message "The accounts file is not readable JSON: $path" -Hint 'Fix the JSON, or delete the file and run -Accounts to recreate it.' -Details @($_.Exception.Message))
    }
    if ($null -eq $parsed) { $parsed = [pscustomobject]@{} }

    $entries = @(Get-OptionalProperty -InputObject $parsed -Name 'accounts' | Where-Object { $null -ne $_ })
    return [pscustomobject]@{
        Path     = $path
        Default  = [string](Get-OptionalProperty -InputObject $parsed -Name 'default')
        Accounts = [object[]]@($entries | ForEach-Object { ConvertTo-AccountEntry -Entry $_ })
    }
}

function Save-AccountsConfig {
    param([Parameter(Mandatory)]$Config)

    $path = Get-AccountsFilePath
    $document = [pscustomobject]@{
        version = 1
        default = [string]$Config.Default
        accounts = [object[]]@($Config.Accounts | ForEach-Object {
                $keptToken = [string](Get-OptionalProperty -InputObject $_ -Name 'storedToken')
                [pscustomobject]@{
                    id       = [string]$_.id
                    login    = [string]$_.login
                    token    = if ($keptToken -and -not $_.token) { $keptToken } else { Protect-StoredToken -Token ([string]$_.token) }
                    gitName  = [string]$_.gitName
                    gitEmail = [string]$_.gitEmail
                }
            })
    }
    $json = ($document | ConvertTo-Json -Depth 5) + [Environment]::NewLine

    # Write beside the target and move it in, so an interrupted save cannot corrupt the file
    # that holds both PATs.
    $tempPath = "$path.tmp"
    [System.IO.File]::WriteAllText($tempPath, $json, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $tempPath -Destination $path -Force
    return $path
}

function New-SeedAccountsConfig {
    $accounts = [object[]]@($SEED_ACCOUNT_IDS | ForEach-Object {
            [pscustomobject]@{ id = $_; login = $_; token = ''; gitName = ''; gitEmail = '' }
        })
    return [pscustomobject]@{
        Path     = Get-AccountsFilePath
        Default  = ''
        Accounts = $accounts
    }
}

function Get-AccountEntry {
    param(
        [Parameter(Mandatory)]$Config,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Id
    )
    $match = @($Config.Accounts | Where-Object { $_.id -eq $Id }) | Select-Object -First 1
    if ($match) { return $match }

    $known = @($Config.Accounts | ForEach-Object { $_.id })
    $knownText = if ($known.Count -gt 0) { $known -join ', ' } else { 'none yet' }
    throw (New-ToolException -Message "Unknown account '$Id'." -Hint "Known accounts: $knownText. Add another with -Accounts -AddAccount <id>.")
}

function Test-IsClearAccountValue {
    param([string]$Value)
    return ($ACCOUNT_CLEAR_VALUES -contains [string]$Value)
}

function Read-PatFromPrompt {
    param([Parameter(Mandatory)][string]$AccountId)

    $path = Get-AccountsFilePath
    Write-Host ''
    Write-Host "Paste the GitHub PAT for '$AccountId'. Input is hidden and stored only in $path." -ForegroundColor Cyan
    Write-Host 'Classic token: repo scope. Fine-grained: Contents, Pull requests and Issues read/write.' -ForegroundColor DarkGray
    Write-Host 'Create one at https://github.com/settings/tokens' -ForegroundColor DarkGray

    try {
        $secure = Read-Host -Prompt 'Token' -AsSecureString
    }
    catch {
        throw (New-ToolException -Message 'The token could not be read from this terminal.' -Hint "Edit $path directly and set the token field for '$AccountId'." -Details @($_.Exception.Message))
    }
    if ($null -eq $secure -or $secure.Length -eq 0) {
        throw (New-ToolException -Message 'No token was entered.' -Hint "Edit $path directly, or run -Accounts -TokenFor $AccountId again.")
    }

    $pointer = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try { $plain = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer) }
    finally { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }

    $plain = ([string]$plain).Trim()
    if (-not $plain) {
        throw (New-ToolException -Message 'No token was entered.' -Hint "Edit $path directly, or run -Accounts -TokenFor $AccountId again.")
    }
    if ($plain.IndexOf(' ') -ge 0) {
        throw (New-ToolException -Message 'The pasted value contains a space, so it is not a PAT.' -Hint 'Copy the token again without surrounding spaces or quotes.')
    }
    return $plain
}

function Show-AccountList {
    param([Parameter(Mandatory)]$Config)

    Write-Host ''
    Write-SectionTitle 'GitHub Accounts'
    $accounts = @($Config.Accounts)
    if ($accounts.Count -eq 0) {
        Write-Host '  No accounts yet.' -ForegroundColor Yellow
    }

    for ($index = 0; $index -lt $accounts.Count; $index++) {
        $entry = $accounts[$index]
        $isActive = [bool]($Config.Default -and $entry.id -eq $Config.Default)
        $marker = if ($isActive) { '[*]' } else { '[ ]' }
        $pat = if (-not [string]::IsNullOrWhiteSpace($entry.token)) { 'PAT set' }
        elseif (Get-OptionalProperty -InputObject $entry -Name 'storedToken') { 'PAT locked' }
        else { 'PAT missing' }
        $identity = Get-AccountGitIdentity -Account $entry
        $identity = "$($identity.Name) <$($identity.Email)>"
        $color = if ($isActive) { 'Green' } else { 'Gray' }
        Write-Host ('  {0} {1,-16} {2,-12} {3}' -f $marker, $entry.id, $pat, $identity) -ForegroundColor $color
    }

    $activeLabel = if ($Config.Default) { $Config.Default } else { 'none' }
    Write-Host ''
    Write-Host ('  Active account  {0}' -f $activeLabel) -ForegroundColor Cyan
    Write-Host ('  Accounts file   {0}' -f $Config.Path) -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '  -TokenFor <id>               paste and store a PAT' -ForegroundColor DarkGray
    Write-Host '  -SetActive <id>              act as that account by default (none clears it)' -ForegroundColor DarkGray
    Write-Host '  -rename <old>=<new>          rename an account, keeping its PAT' -ForegroundColor DarkGray
    Write-Host '  -Verify                      confirm each PAT belongs to the account it is filed under' -ForegroundColor DarkGray
    Write-Host '  -Account <id>                act as that account for one run only' -ForegroundColor DarkGray
}

function Set-ActiveAccountAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $requested = [string]$Options.SetActive
    if (Test-IsClearAccountValue -Value $requested) {
        if (-not $Config.Default) { return 'already has no active account' }
        if ($Options.DryRun) { Write-LogDryRun "clear the active account (currently '$($Config.Default)')"; return 'active account cleared' }
        $Config.Default = ''
        $null = Save-AccountsConfig -Config $Config
        Write-LogSuccess 'No account is active now; pass -Account <id> to pick one per run.'
        return 'active account cleared'
    }

    $entry = Get-AccountEntry -Config $Config -Id $requested
    if ($Config.Default -eq $entry.id) { return "already active: '$($entry.id)'" }
    if ($Options.DryRun) { Write-LogDryRun "set the active account to '$($entry.id)'"; return "active account would be '$($entry.id)'" }

    $Config.Default = $entry.id
    $null = Save-AccountsConfig -Config $Config
    Write-LogSuccess "Active account is now '$($entry.id)'. Runs without -Account act as it."
    return "active account: $($entry.id)"
}

function Set-AccountTokenAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $entry = Get-AccountEntry -Config $Config -Id ([string]$Options.TokenFor)
    if ($Options.DryRun) {
        Write-LogDryRun "prompt for the PAT of '$($entry.id)'"
        return "would store a PAT for '$($entry.id)'"
    }

    $token = Read-PatFromPrompt -AccountId $entry.id
    $entry.token = $token
    if (-not $script:RedactSecrets.Contains($token)) { $script:RedactSecrets.Add($token) }
    $null = Save-AccountsConfig -Config $Config
    Write-LogSuccess "PAT stored for '$($entry.id)'. Confirm it with -Accounts -Verify."
    return "PAT stored for '$($entry.id)'"
}

function Add-AccountAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $id = [string]$Options.AddAccount
    if ($id -notmatch $ACCOUNT_ID_PATTERN) {
        throw (New-ToolException -Message "'$id' is not a valid account id." -Hint 'A GitHub login is 1-39 characters of letters, digits, and dashes: drnx64, chqrlzz-dev.')
    }
    if (@($Config.Accounts | Where-Object { $_.id -eq $id }).Count -gt 0) {
        throw (New-ToolException -Message "Account '$id' already exists." -Hint "Give it a PAT with -Accounts -TokenFor $id.")
    }
    if ($Options.DryRun) { Write-LogDryRun "add account '$id'"; return "would add account '$id'" }

    $Config.Accounts = [object[]](@($Config.Accounts) + [pscustomobject]@{ id = $id; login = $id; token = ''; gitName = ''; gitEmail = '' })
    $null = Save-AccountsConfig -Config $Config
    Write-LogSuccess "Account '$id' added."
    Write-LogInfo "Next: -Accounts -TokenFor $id"
    return "account '$id' added"
}

function Remove-AccountAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $entry = Get-AccountEntry -Config $Config -Id ([string]$Options.RemoveAccount)
    if ($Options.DryRun) {
        Write-LogDryRun "remove account '$($entry.id)' and its stored PAT"
        return "would remove account '$($entry.id)'"
    }

    $Config.Accounts = [object[]]@($Config.Accounts | Where-Object { $_.id -ne $entry.id })
    $wasActive = $Config.Default -eq $entry.id
    if ($wasActive) { $Config.Default = '' }
    $null = Save-AccountsConfig -Config $Config

    if ($wasActive) { Write-LogWarning "Account '$($entry.id)' removed; it was active, so no account is active now." }
    else { Write-LogSuccess "Account '$($entry.id)' removed, PAT included." }
    return "account '$($entry.id)' removed"
}

function Resolve-RenameArguments {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $value = [string]$Options.Rename
    $separator = $value.IndexOf('=')
    if ($separator -gt 0) {
        $currentId = $value.Substring(0, $separator)
        $newId = $value.Substring($separator + 1)
        if ($Options.Account -and [string]$Options.Account -ne $currentId) {
            throw (New-ToolException -Message "-Account names '$($Options.Account)' but -rename starts from '$currentId'." -Hint 'Use one form: -rename <old>=<new>, or -Account <old> -rename <new>.')
        }
        return @{ CurrentId = $currentId; NewId = $newId }
    }

    $currentId = if ($Options.Account) { [string]$Options.Account } else { [string]$Config.Default }
    if (-not $currentId) {
        throw (New-ToolException -Message 'No account to rename.' -Hint 'Either form works: -rename <old>=<new>, or -Account <old> -rename <new>.')
    }
    return @{ CurrentId = $currentId; NewId = $value }
}

function Rename-AccountAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $names = Resolve-RenameArguments -Options $Options -Config $Config
    $currentId = $names.CurrentId
    $newId = $names.NewId

    $entry = Get-AccountEntry -Config $Config -Id $currentId
    if ([string]::IsNullOrWhiteSpace($newId)) {
        throw (New-ToolException -Message 'The new account id is empty.' -Hint 'Use -rename <old>=<new>, for example -rename chqrlzz-dev=psychiotric-sudo.')
    }
    if ($newId -notmatch $ACCOUNT_ID_PATTERN) {
        throw (New-ToolException -Message "'$newId' is not a valid account id." -Hint 'A GitHub login is 1-39 characters of letters, digits, and dashes: drnx64, psychiotric-sudo.')
    }
    if ($newId -eq $entry.id) { return "already named '$newId'" }
    if (@($Config.Accounts | Where-Object { $_.id -eq $newId }).Count -gt 0) {
        throw (New-ToolException -Message "Account '$newId' already exists." -Hint 'Rename or remove that account first.')
    }
    if ($Options.DryRun) {
        Write-LogDryRun "rename account '$currentId' to '$newId'"
        return "would rename '$currentId' to '$newId'"
    }

    # The login only follows the id when it was merely a copy of it. A login that -Verify
    # corrected from the token is real information and stays put.
    $loginWasTheLabel = $entry.login -eq $entry.id
    $entry.id = $newId
    if ($loginWasTheLabel) { $entry.login = $newId }
    $wasActive = $Config.Default -eq $currentId
    if ($wasActive) { $Config.Default = $newId }
    $null = Save-AccountsConfig -Config $Config

    Write-LogSuccess "Account '$currentId' is now '$newId'. PAT kept."
    if ($wasActive) { Write-LogInfo "The active account followed the rename; -Account $newId now selects it." }
    if (-not $loginWasTheLabel) { Write-LogInfo "Login kept as '$($entry.login)'; confirm with -Accounts -Verify." }
    return "renamed '$currentId' to '$newId'"
}

function Get-TokenFacts {
    param([Parameter(Mandatory)][string]$Token)
    try {
        $response = Invoke-WebRequest -Uri "$GITHUB_API_BASE_URL/user" -Method Get -UseBasicParsing -ErrorAction Stop -TimeoutSec $GITHUB_API_TIMEOUT_SECONDS -Headers @{
            Authorization = "Bearer $Token"; 'User-Agent' = $USER_AGENT; Accept = 'application/vnd.github+json'
        }
    }
    catch { return '' }
    Update-GitHubRateLimit -Response $response
    $facts = [System.Collections.Generic.List[string]]::new()
    $scopes = [string]($response.Headers['X-OAuth-Scopes'] | Select-Object -First 1)
    if ($scopes) { $facts.Add("scopes: $scopes") }
    $expiry = [string]($response.Headers['github-authentication-token-expiration'] | Select-Object -First 1)
    if ($expiry) { $facts.Add("expires: $expiry") }
    if ($facts.Count -eq 0) { return '' }
    return '  (' + ($facts -join '; ') + ')'
}

function Test-AccountTokensAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Config
    )
    $accounts = @($Config.Accounts)
    if ($accounts.Count -eq 0) { return 'no accounts to verify' }
    if ($Options.DryRun) {
        Write-LogDryRun "GET /user with each of the $($accounts.Count) stored PAT(s)"
        return 'would verify every stored PAT'
    }

    $okCount = 0
    $correctedCount = 0
    $failedCount = 0
    foreach ($entry in $accounts) {
        if ([string]::IsNullOrWhiteSpace($entry.token)) {
            Write-Host ("  [ ] {0,-16} no PAT stored" -f $entry.id) -ForegroundColor DarkGray
            continue
        }
        try {
            $user = Invoke-GitHubApi -Method 'Get' -Endpoint 'user' -Token $entry.token -Operation "Verifying the PAT for '$($entry.id)'"
            $login = [string]$user.login
            $tokenFacts = Get-TokenFacts -Token $entry.token
            if ($login -ne $entry.login) {
                $previousLogin = $entry.login
                $entry.login = $login
                $correctedCount++
                Write-LogWarning "'$($entry.id)': stored login '$previousLogin' corrected to '$login' - this PAT belongs to @$login."
            }
            $okCount++
            Write-Host ("  [ok] {0,-16} authenticated as @{1}{2}" -f $entry.id, $login, $tokenFacts) -ForegroundColor Green
        }
        catch {
            $failedCount++
            Write-Host ("  [x]  {0,-16} {1}" -f $entry.id, $_.Exception.Message) -ForegroundColor Red
        }
    }
    if ($correctedCount -gt 0) { $null = Save-AccountsConfig -Config $Config }

    $summary = "$okCount ok, $failedCount failed$(if ($correctedCount -gt 0) { ", $correctedCount login corrected" })"
    return $summary
}

function Invoke-AccountWorkflow {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )

    $stepName = 'GitHub accounts'
    Enter-Step -Report $Report -Name $stepName
    Initialize-ProcessSettings

    $config = Get-AccountsConfig
    if ($null -eq $config) {
        $config = New-SeedAccountsConfig
        if (-not $Options.DryRun) {
            $createdPath = Save-AccountsConfig -Config $config
            Write-LogInfo "Created $createdPath with starter accounts; add a PAT with -Accounts -TokenFor <id>."
        }
        else { Write-LogDryRun "create $ACCOUNTS_FILE_NAME with starter accounts" }
    }

    $detail = ''
    if ($Options.SetActive) { $detail = Set-ActiveAccountAction -Options $Options -Config $config }
    elseif ($Options.TokenFor) { $detail = Set-AccountTokenAction -Options $Options -Config $config }
    elseif ($Options.AddAccount) { $detail = Add-AccountAction -Options $Options -Config $config }
    elseif ($Options.RemoveAccount) { $detail = Remove-AccountAction -Options $Options -Config $config }
    elseif ($Options.Rename) { $detail = Rename-AccountAction -Options $Options -Config $config }
    elseif ($Options.Verify) { $detail = Test-AccountTokensAction -Options $Options -Config $config }
    else {
        Show-AccountList -Config $config
        $activeLabel = if ($config.Default) { $config.Default } else { 'none' }
        $detail = "$(@($config.Accounts).Count) account(s), active: $activeLabel"
    }

    $isMutation = [bool]($Options.SetActive -or $Options.TokenFor -or $Options.AddAccount -or $Options.RemoveAccount -or $Options.Rename)
    $outcome = if ($isMutation -and $Options.DryRun) { 'Planned' } else { 'Success' }
    Write-StepResult -Report $Report -Name $stepName -Outcome $outcome -Detail $detail
}

# ---- module: 07-context.ps1 ----
# ----------------------------------------------------------------------------
# Context: environment, repository, token
# ----------------------------------------------------------------------------
function New-ToolContext {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    Enter-Step -Report $Report -Name 'Validate environment'
    Initialize-ProcessSettings
    Confirm-GitIsInstalled

    $allowNoRemote = (Test-QuickActionIsLocal -Options $Options) -or
        ((Test-AnyInspectActionRequested -Options $Options) -and -not $Options.Status -and -not $Options.Sync)
    $repository = Get-RepositoryContext -AllowNoRemote:$allowNoRemote
    Resolve-AutomaticBranch -Options $Options -Repository $repository
    $requestedAccount = Resolve-RequestedAccountId -Options $Options -Repository $repository
    $auth = Resolve-RunAuthentication -Repository $repository -RequestedAccount $requestedAccount -IsDryRun ([bool]$Options.DryRun) -TokenRequired (Test-GitHubApiRequired -Options $Options)
    $token = if ($auth) {
        [pscustomobject]@{ Value = $auth.Value; Source = $auth.Source; Kind = $auth.Kind }
    }
    else { $null }

    # Account tokens drive the one-off git credential helper, so the value has to be reachable
    # from inside git without ever appearing on a command line. The session value is restored
    # when the run finishes.
    if ($token -and $token.Kind -eq 'account') {
        $script:PreviousGhToken = $env:GH_TOKEN
        $script:GhTokenTouched = $true
        $env:GH_TOKEN = $token.Value
    }

    $targetBranch = if ($Options.Branch) { $Options.Branch } else { $repository.CurrentBranch }
    $context = [pscustomobject]@{
        Options      = $Options
        Repository   = $repository
        Token        = $token
        Account      = if ($auth) { $auth.Account } else { $null }
        Report       = $Report
        TargetBranch = $targetBranch
        CommitHash   = $null
    }

    if (-not $Options.Action -and -not $Options.Status -and -not (Test-AnyInspectActionRequested -Options $Options) -and
        -not (Test-AnyReviewActionRequested -Options $Options)) {
        Confirm-WorkflowPreconditions -Context $context
    }
    if ((Test-GitHubApiRequired -Options $Options) -and -not $Options.DryRun) { Confirm-TokenIsAccepted -Context $context }

    $tokenSource = if ($token) { $token.Source }
    elseif ($Options.DryRun -and (Test-GitHubApiRequired -Options $Options)) { 'no token (dry run)' }
    else { 'no token (not needed)' }
    $repositoryLabel = if ($repository.Owner) { "$($repository.Owner)/$($repository.Name)" } else { Split-Path -Leaf $repository.Root }
    $detail = "$repositoryLabel @ $($repository.DisplayBranch), as $($tokenSource)"
    Write-StepResult -Report $Report -Name 'Validate environment' -Outcome 'Success' -Detail $detail
    return $context
}

function Restore-SessionEnvironment {
    if (-not $script:GhTokenTouched) { return }
    if ($null -eq $script:PreviousGhToken -or -not $script:PreviousGhToken) {
        Remove-Item -LiteralPath Env:GH_TOKEN -ErrorAction SilentlyContinue
    }
    else { $env:GH_TOKEN = $script:PreviousGhToken }
    $script:GhTokenTouched = $false
}

function Initialize-ProcessSettings {
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
    $env:GIT_TERMINAL_PROMPT = '0'
    try { [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false) }
    catch { Write-LogDebug "Console encoding unchanged: $($_.Exception.Message)" }
}

function Confirm-GitIsInstalled {
    if (Get-Command git -ErrorAction SilentlyContinue) {
        Write-LogDebug (Get-GitOutputOrNull -Arguments @('--version'))
        return
    }
    throw (New-ToolException -Message 'Git is not installed or not on PATH.' -Hint 'Install from https://git-scm.com/downloads (Windows: winget install --id Git.Git -e), then reopen the terminal.')
}

function Get-RepositoryContext {
    param([switch]$AllowNoRemote)
    $insideWorkTree = Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree')
    if ($insideWorkTree -ne 'true') {
        throw (New-ToolException -Message 'The current directory is not inside a Git working tree.' -Hint 'Change into a repository folder, or create one with "git init".')
    }

    $root = Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel')
    $remoteName = $DEFAULT_REMOTE_NAME
    $remoteUrl = ''
    $coordinates = @{ Owner = $null; Name = $null }
    $hasRemote = $true
    try {
        $remoteName = Get-RemoteName -Root $root
        $remoteUrl = Get-GitOutputOrNull -Arguments @('config', '--get', "remote.$remoteName.url") -WorkingDirectory $root
        $coordinates = ConvertFrom-GitHubRemoteUrl -Url $remoteUrl
    }
    catch {
        if (-not $AllowNoRemote) { throw }
        $hasRemote = $false
        Write-LogDebug "Continuing without a GitHub remote: $($_.Exception.Message)"
    }
    $currentBranch = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', '-q', 'HEAD') -WorkingDirectory $root
    $displayBranch = if ($currentBranch) { $currentBranch } else { 'HEAD (detached)' }

    return [pscustomobject]@{
        Root          = $root
        Owner         = $coordinates.Owner
        Name          = $coordinates.Name
        RemoteName    = $remoteName
        RemoteUrl     = $remoteUrl
        CurrentBranch = $currentBranch
        DisplayBranch = $displayBranch
        DefaultBranch = if ($hasRemote) { Get-DefaultBranchName -Root $root -RemoteName $remoteName -CacheKey ('{0}/{1}' -f $coordinates.Owner, $coordinates.Name).ToLowerInvariant() }
        elseif ($currentBranch) { $currentBranch }
        else { $FALLBACK_DEFAULT_BRANCH }
    }
}

function Get-RemoteName {
    param([Parameter(Mandatory)][string]$Root)
    $result = Invoke-GitCommand -Arguments @('remote') -WorkingDirectory $Root
    Confirm-GitSucceeded -Result $result -Operation 'Listing remotes'

    if ($result.Output -contains $DEFAULT_REMOTE_NAME) { return $DEFAULT_REMOTE_NAME }
    if ($result.Output.Count -eq 1) { return $result.Output[0] }
    throw (New-ToolException -Message "No remote named '$DEFAULT_REMOTE_NAME' is configured." -Hint "Add one: git remote add $DEFAULT_REMOTE_NAME https://github.com/OWNER/REPO.git")
}

function ConvertFrom-GitHubRemoteUrl {
    param([Parameter(Mandatory)][string]$Url)
    $pattern = '^(?:https?://(?:[^@/]+@)?|ssh://(?:[^@/]+@)?|git@)github\.com[:/]+(?<owner>[^/]+)/(?<repo>[^/]+?)(?:\.git)?/?$'
    $match = [regex]::Match($Url, $pattern)
    if (-not $match.Success) {
        throw (New-ToolException -Message "The remote URL is not a github.com repository: $Url" -Hint 'This tool supports github.com HTTPS and SSH remotes.')
    }
    return @{ Owner = $match.Groups['owner'].Value; Name = $match.Groups['repo'].Value }
}

function Get-DefaultBranchName {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$RemoteName,
        [string]$CacheKey = ''
    )
    $symbolicHead = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', "refs/remotes/$RemoteName/HEAD") -WorkingDirectory $Root
    if ($symbolicHead) { return $symbolicHead -replace ('^' + [regex]::Escape($RemoteName) + '/'), '' }

    $cachedBranch = Get-CachedDefaultBranch -CacheKey $CacheKey
    if ($cachedBranch) { return $cachedBranch }

    $probe = Invoke-GitCommand -Arguments ($GIT_REMOTE_PROBE_OPTIONS + @('ls-remote', '--symref', $RemoteName, 'HEAD')) -WorkingDirectory $Root
    $match = [regex]::Match(($probe.Output -join "`n"), 'ref:\s+refs/heads/(?<branch>\S+)\s+HEAD')
    if ($probe.ExitCode -eq 0 -and $match.Success) {
        Save-CachedDefaultBranch -CacheKey $CacheKey -Branch $match.Groups['branch'].Value
        return $match.Groups['branch'].Value
    }

    Write-LogWarning "Default branch could not be detected. Assuming '$FALLBACK_DEFAULT_BRANCH'."
    return $FALLBACK_DEFAULT_BRANCH
}

function Get-CachedDefaultBranch {
    param([string]$CacheKey)
    if (-not $CacheKey) { return $null }
    $state = Read-ToolState
    if (-not $state.branchCache.ContainsKey($CacheKey)) { return $null }
    $parts = ([string]$state.branchCache[$CacheKey]) -split '\|'
    if ($parts.Count -ne 2) { return $null }
    $savedAt = [datetime]::MinValue
    $isParsed = [datetime]::TryParse($parts[1], [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind, [ref]$savedAt)
    if (-not $isParsed -or ([datetime]::UtcNow - $savedAt.ToUniversalTime()).TotalDays -gt $DEFAULT_BRANCH_CACHE_DAYS) { return $null }
    return $parts[0]
}

function Save-CachedDefaultBranch {
    param([string]$CacheKey, [Parameter(Mandatory)][string]$Branch)
    if (-not $CacheKey) { return }
    try {
        $state = Read-ToolState
        $state.branchCache[$CacheKey] = '{0}|{1}' -f $Branch, [datetime]::UtcNow.ToString('o')
        Save-ToolState -State $state
    }
    catch { Write-LogDebug "Default branch cache not saved: $($_.Exception.Message)" }
}

function Get-LegacyToken {
    param(
        [Parameter(Mandatory)]$Repository,
        [Parameter(Mandatory)][bool]$IsDryRun
    )
    $searchDirectories = @((Get-Location).ProviderPath, $Repository.Root) |
        ForEach-Object { [System.IO.Path]::GetFullPath($_) } |
        Select-Object -Unique

    foreach ($directory in $searchDirectories) {
        $envFilePath = Join-Path $directory $ENV_FILE_NAME
        if (-not (Test-Path -LiteralPath $envFilePath -PathType Leaf)) { continue }

        $tokenValue = Read-TokenFromEnvFile -EnvFilePath $envFilePath
        if (-not $tokenValue) { continue }

        Write-LogDebug "Token loaded from $envFilePath"
        Write-WarningIfEnvFileIsNotIgnored -EnvFilePath $envFilePath -Repository $Repository
        return [pscustomobject]@{ Value = $tokenValue; Source = $envFilePath }
    }

    $environmentToken = [System.Environment]::GetEnvironmentVariable($TOKEN_VARIABLE_NAME)
    if ($environmentToken) {
        return [pscustomobject]@{ Value = $environmentToken; Source = "`$env:$TOKEN_VARIABLE_NAME" }
    }
    return $null
}

function Test-AnyAccountHasToken {
    param([AllowNull()]$Config)
    if (-not $Config) { return $false }
    foreach ($entry in @($Config.Accounts)) {
        if (-not [string]::IsNullOrWhiteSpace([string]$entry.token)) { return $true }
    }
    return $false
}

function Resolve-RunAuthentication {
    param(
        [Parameter(Mandatory)]$Repository,
        [string]$RequestedAccount,
        [Parameter(Mandatory)][bool]$IsDryRun,
        [bool]$TokenRequired = $true
    )

    $config = Get-AccountsConfig
    $account = $null

    if ($RequestedAccount) {
        if ($null -eq $config) {
            throw (New-ToolException -Message "Account '$RequestedAccount' cannot be used: there is no $ACCOUNTS_FILE_NAME." -Hint 'Run -Accounts to create it, then -Accounts -TokenFor <id> to store that account PAT.')
        }
        $account = Get-AccountEntry -Config $config -Id $RequestedAccount
    }
    elseif ($config -and $config.Default) {
        $defaultId = [string]$config.Default
        $account = @($config.Accounts | Where-Object { $_.id -eq $defaultId }) | Select-Object -First 1
        if (-not $account) {
            Write-LogWarning "The active account '$defaultId' is not listed in $ACCOUNTS_FILE_NAME. Falling back to the legacy token."
        }
    }

    if ($account -and -not [string]::IsNullOrWhiteSpace([string]$account.token)) {
        $accountToken = [string]$account.token
        if (-not $script:RedactSecrets.Contains($accountToken)) { $script:RedactSecrets.Add($accountToken) }
        Write-LogDebug "Using the PAT of account '$($account.id)'"
        return [pscustomobject]@{
            Value   = $accountToken
            Source  = "account '$($account.id)'"
            Kind    = 'account'
            Account = $account
        }
    }

    $legacy = Get-LegacyToken -Repository $Repository -IsDryRun $IsDryRun
    if ($account) {
        # An account was named but has no PAT yet: keep the repository working on the legacy
        # token instead of failing, and say exactly how to fix it.
        if ($legacy) {
            Write-LogWarning "Account '$($account.id)' has no PAT yet, so the run uses the legacy token from $($legacy.Source). Add one with -Accounts -TokenFor $($account.id)."
        }
        elseif ($IsDryRun -or -not $TokenRequired) {
            if ($IsDryRun -and $TokenRequired) {
                Write-LogWarning "Account '$($account.id)' has no PAT and no legacy $TOKEN_VARIABLE_NAME was found. Continuing because -DryRun sends no API requests."
            }
            return $null
        }
        else {
            throw (New-ToolException -Message "Account '$($account.id)' has no PAT stored." -Hint "Add one with -Accounts -TokenFor $($account.id), or pass -Account with an account that has a PAT." -Details @(
                    "Accounts file: $(Get-AccountsFilePath)",
                    'Classic token: repo scope. Fine-grained token: Contents, Pull requests and Issues read/write.'))
        }
    }

    if ($legacy) {
        if (Test-AnyAccountHasToken -Config $config) {
            Write-LogWarning "No account selected, so the legacy token from $($legacy.Source) is used. Pass -Account <id> for one run, or -Accounts -SetActive <id> to remember one."
        }
        return [pscustomobject]@{
            Value   = $legacy.Value
            Source  = $legacy.Source
            Kind    = 'legacy'
            Account = $null
        }
    }

    if (-not $TokenRequired) { return $null }
    if ($IsDryRun) {
        Write-LogWarning "$TOKEN_VARIABLE_NAME not found. Continuing because -DryRun sends no API requests."
        return $null
    }
    throw (New-ToolException -Message "$TOKEN_VARIABLE_NAME was not found in an account, a .env file, or the environment." -Hint 'Provide a token using one of the options below.' -Details @(
            'Add a PAT to an account: -Accounts -TokenFor <id> (or -Accounts to list them).',
            'Select an account for this run: -Account <id>, or make one active with -Accounts -SetActive <id>.',
            "Create a token at https://github.com/settings/tokens (classic: repo scope).",
            "Add this line to .env in the repository root: $TOKEN_VARIABLE_NAME=ghp_yourTokenHere",
            "Or set it for this session: `$env:$TOKEN_VARIABLE_NAME = 'ghp_yourTokenHere'",
            'Add .env to .gitignore so the token is never committed.'))
}

function Read-TokenFromEnvFile {
    param([Parameter(Mandatory)][string]$EnvFilePath)
    $linePattern = "^\s*(?:export\s+)?$TOKEN_VARIABLE_NAME\s*=\s*(?<value>.*?)\s*$"
    foreach ($line in Get-Content -LiteralPath $EnvFilePath) {
        $match = [regex]::Match($line, $linePattern)
        if (-not $match.Success) { continue }

        $value = $match.Groups['value'].Value
        $quoted = [regex]::Match($value, '^(?<quote>["''])(?<inner>.*)\k<quote>$')
        $value = if ($quoted.Success) { $quoted.Groups['inner'].Value } else { $value -replace '\s+#.*$', '' }
        if ($value) { return $value }
    }
    return $null
}

function Write-WarningIfEnvFileIsNotIgnored {
    param(
        [Parameter(Mandatory)][string]$EnvFilePath,
        [Parameter(Mandatory)]$Repository
    )
    $normalizedRoot = [System.IO.Path]::GetFullPath($Repository.Root)
    if (-not $EnvFilePath.StartsWith($normalizedRoot, [System.StringComparison]::OrdinalIgnoreCase)) { return }

    $result = Invoke-GitCommand -Arguments @('check-ignore', '-q', '--', $EnvFilePath) -WorkingDirectory $Repository.Root
    if ($result.ExitCode -eq 1) {
        Write-LogWarning "$ENV_FILE_NAME is not git-ignored. Add it to .gitignore so the token cannot be committed."
    }
}

function Confirm-TokenIsAccepted {
    param([Parameter(Mandatory)]$Context)
    $user = Invoke-GitHubApi -Method 'Get' -Endpoint 'user' -Token $Context.Token.Value -Operation 'Authenticating with GitHub'
    $login = [string]$user.login
    Write-LogDebug "Authenticated as @$login"

    # A PAT filed under the wrong account would push and merge as the wrong person, so say
    # it loudly instead of letting the run quietly use the other identity.
    if ($Context.Account -and $Context.Account.login -and $login -ne [string]$Context.Account.login) {
        Write-LogWarning "The PAT stored for '$($Context.Account.id)' belongs to @$login, not @$($Context.Account.login). Re-paste it with -Accounts -TokenFor $($Context.Account.id), or run -Accounts -Verify."
    }
}

function Confirm-WorkflowPreconditions {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $repository = $Context.Repository
    $targetBranch = $Context.TargetBranch

    if ($options.Branch) { Confirm-RefNameIsValid -Arguments @('check-ref-format', '--branch', $options.Branch) -Description "branch name '$($options.Branch)'" -Context $Context }
    if ($options.Tag) { Confirm-RefNameIsValid -Arguments @('check-ref-format', "refs/tags/$($options.Tag)") -Description "tag name '$($options.Tag)'" -Context $Context }

    if ((Test-ShouldPushBranch -Options $options) -and -not $targetBranch) {
        throw (New-ToolException -Message 'HEAD is detached, so there is no branch to push.' -Hint 'Create one with -Branch <name>.')
    }
    if ($options.Force -and $targetBranch -and $targetBranch -in (Get-ProtectedBranchNames -Repository $repository)) {
        Confirm-DestructiveAction -Options $options -Description "Force-pushing '$targetBranch' rewrites shared history."
    }
    if ($options.Pr -and $targetBranch -eq $repository.DefaultBranch) {
        throw (New-ToolException -Message "Cannot open a pull request from the default branch '$targetBranch'." -Hint 'Use -Branch <name> to work on a separate branch.')
    }
    $tagExists = $options.Tag -and (Test-GitRefExists -Ref "refs/tags/$($options.Tag)" -Root $repository.Root)
    if ($tagExists -and -not $options.Release) {
        throw (New-ToolException -Message "Tag '$($options.Tag)' already exists." -Hint "Choose a new tag name, or delete the old one with: git tag -d $($options.Tag)")
    }
}

function Confirm-RefNameIsValid {
    param(
        [Parameter(Mandatory)][string[]]$Arguments,
        [Parameter(Mandatory)][string]$Description,
        [Parameter(Mandatory)]$Context
    )
    $result = Invoke-GitCommand -Arguments $Arguments -WorkingDirectory $Context.Repository.Root
    if ($result.ExitCode -eq 0) { return }
    throw (New-ToolException -Message "Invalid $Description." -Hint 'Names cannot contain spaces, "~", "^", ":", "?", "*", "[", "\", "..", or end with ".lock" or "/".')
}

# ---- module: 08-workflow-steps.ps1 ----
# ----------------------------------------------------------------------------
# Workflow steps
# ----------------------------------------------------------------------------
function Get-GitIdentityArguments {
    param([Parameter(Mandatory)]$Context)

    $account = $Context.Account
    if (-not $account) { return @() }
    $identity = Get-AccountGitIdentity -Account $account
    return @('-c', "user.name=$($identity.Name)", '-c', "user.email=$($identity.Email)")
}

function Get-GitCredentialArguments {
    param([Parameter(Mandatory)]$Context)

    # Only an account PAT authenticates git itself. A legacy .env token keeps using the
    # normal credential helper, so repositories that still ship a .env behave exactly as
    # before. The helper reads $GH_TOKEN from the environment, so the value never reaches a
    # command line, a log line, or the git config.
    if (-not $Context.Token -or $Context.Token.Kind -ne 'account') { return @() }
    if ([string]::IsNullOrWhiteSpace([string]$Context.Token.Value)) { return @() }
    return @(
        '-c', 'credential.helper=',
        '-c', 'credential.helper=!f(){ echo username=x-access-token; echo password=$GH_TOKEN; }; f'
    )
}

function Invoke-GitNetworkMutation {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Arguments,
        [Parameter(Mandatory)][string]$Operation
    )
    $credentials = @(Get-GitCredentialArguments -Context $Context)
    return Invoke-GitMutation -Context $Context -Arguments ($credentials + $Arguments) -Operation $Operation
}

function Resolve-BranchStartPoint {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$From
    )
    $repository = $Context.Repository
    $remote = $repository.RemoteName
    $name = if ($From -like "$remote/*") { $From.Substring($remote.Length + 1) } else { $From }

    # Refresh the remote-tracking refs, otherwise -From main silently branches off a
    # base that is days old and the pull request opens with merge conflicts.
    Invoke-GitNetworkMutation -Context $Context -Arguments @('fetch', $remote, '--prune') -Operation "Fetching from '$remote'" | Out-Null

    # The fetched remote branch wins over a stale local one so 'main' means origin/main.
    foreach ($candidate in @("$remote/$name", $From)) {
        $resolved = Get-GitOutputOrNull -Arguments @('rev-parse', '--verify', '--quiet', "$candidate^{commit}") -WorkingDirectory $repository.Root
        if ($resolved) { return $candidate }
    }

    throw (New-ToolException -Message "'$From' does not name a commit that '$remote' or this repository knows." -Hint 'Use a branch (-From main or -From origin/main), a tag, or a commit hash.')
}

function Invoke-BranchSwitch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Switch branch'
    Enter-Step -Report $Context.Report -Name $stepName

    $branch = $Context.Options.Branch
    $repository = $Context.Repository
    if ($branch -eq $repository.CurrentBranch) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "already on '$branch'"
        return
    }

    $existsLocally = Test-GitRefExists -Ref "refs/heads/$branch" -Root $repository.Root
    $existsOnRemote = Test-GitRefExists -Ref "refs/remotes/$($repository.RemoteName)/$branch" -Root $repository.Root
    $isExistingBranch = $existsLocally -or $existsOnRemote

    if (-not $isExistingBranch -and $Context.Options.From) {
        $startPoint = Resolve-BranchStartPoint -Context $Context -From $Context.Options.From
        Invoke-GitMutation -Context $Context -Arguments @('checkout', '-b', $branch, $startPoint) -Operation "Creating branch '$branch' from '$startPoint'" | Out-Null
        Complete-Step -Context $Context -Name $stepName -Detail "created '$branch' from '$startPoint'"
        return
    }

    $arguments = if ($isExistingBranch) { @('checkout', $branch) } else { @('checkout', '-b', $branch) }

    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Switching to branch '$branch'" | Out-Null
    $action = if ($isExistingBranch) { 'switched to' } else { 'created' }
    $detail = if ($isExistingBranch -and $Context.Options.From) {
        "$action '$branch' (-From ignored, the branch already exists)"
    }
    else { "$action '$branch'" }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

function Get-StageIgnorePatterns {
    param([Parameter(Mandatory)][string]$Root)
    $path = Join-Path $Root $TOOL_IGNORE_FILE_NAME
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return @() }

    $patterns = [System.Collections.Generic.List[string]]::new()
    foreach ($line in [System.IO.File]::ReadAllLines($path)) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }
        $patterns.Add(($trimmed -replace '\\', '/'))
    }
    return @($patterns)
}

function Get-IgnoredStagePaths {
    param([Parameter(Mandatory)]$Context)
    $patterns = @(Get-StageIgnorePatterns -Root $Context.Repository.Root)
    if ($patterns.Count -eq 0) { return @() }

    $matchers = @($patterns | ForEach-Object {
            [System.Management.Automation.WildcardPattern]::new($_, [System.Management.Automation.WildcardOptions]::IgnoreCase)
        })
    $result = Invoke-GitCommand -Arguments @('ls-files', '--modified', '--others', '--exclude-standard') -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation "Listing the changes $TOOL_IGNORE_FILE_NAME applies to"

    return @($result.Output | Where-Object { $_ } | Where-Object {
            $candidate = $_
            @($matchers | Where-Object { $_.IsMatch($candidate) }).Count -gt 0
        })
}

function Invoke-Staging {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Stage changes'
    Enter-Step -Report $Context.Report -Name $stepName

    if ($Context.Options.All) {
        $arguments = @('add', '-A', '--', '.', ":(exclude,glob)**/$ENV_FILE_NAME")
        $detail = "all changes (excluding $ENV_FILE_NAME files)"

        # -All is the flag that sweeps in files nobody meant to commit, so the ignore list
        # is applied here and only here: an explicit -Path always wins.
        $ignored = @(Get-IgnoredStagePaths -Context $Context)
        foreach ($path in $ignored) { $arguments += ":(exclude,literal)$path" }
        if ($ignored.Count -gt 0) {
            $detail += ", $($ignored.Count) skipped by $TOOL_IGNORE_FILE_NAME"
            Write-LogWarning ("Skipped {0} path(s) listed in {1}: {2}" -f $ignored.Count, $TOOL_IGNORE_FILE_NAME, ($ignored -join ', '))
        }
    }
    else {
        $resolvedPaths = @($Context.Options.Path | ForEach-Object { $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($_) })
        $arguments = @('add', '--') + $resolvedPaths
        $detail = "$($resolvedPaths.Count) path(s)"
    }
    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation 'Staging changes' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

function Test-HasStagedChanges {
    param([Parameter(Mandatory)]$Context)
    $result = Invoke-GitCommand -Arguments @('diff', '--cached', '--quiet') -WorkingDirectory $Context.Repository.Root
    if ($result.ExitCode -eq 0) { return $false }
    if ($result.ExitCode -eq 1) { return $true }
    Confirm-GitSucceeded -Result $result -Operation 'Checking staged changes'
}

function Invoke-Commit {
    param([Parameter(Mandatory)]$Context)
    $stepName = if ($Context.Options.Amend) { 'Amend commit' } else { 'Commit' }
    Enter-Step -Report $Context.Report -Name $stepName

    $hasStagedChanges = Test-HasStagedChanges -Context $Context
    if (-not $hasStagedChanges -and -not $Context.Options.DryRun -and -not $Context.Options.Amend) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'nothing staged (use -All or -Path to stage files)'
        return
    }
    $templateMessage = [string]$Context.Options.Message
    if (-not $templateMessage -and $Context.Options.Amend) {
        $templateMessage = [string](Get-GitOutputOrNull -Arguments @('log', '-1', '--format=%B') -WorkingDirectory $Context.Repository.Root)
    }
    Confirm-VersionedCommitTemplate -Message $templateMessage
    Confirm-NoSecretsStaged -Context $Context
    Confirm-NoLargeFilesStaged -Context $Context
    Invoke-PreCommitChecks -Context $Context
    Save-ActionSnapshot -Context $Context -Action $(if ($Context.Options.Amend) { 'amend' } else { 'commit' })
    if ($Context.Options.Amend -and -not $Context.Options.Force) {
        Write-LogWarning 'Amend rewrites the last commit; pushing it needs -Force (--force-with-lease).'
    }

    $arguments = @(Get-GitIdentityArguments -Context $Context) + @('commit')
    if ($Context.Options.Amend) { $arguments += '--amend' }
    if ($Context.Options.Message) { $arguments += @('-m', $Context.Options.Message) }
    elseif ($Context.Options.Amend) { $arguments += '--no-edit' }

    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation 'Committing' | Out-Null
    if ($Context.Options.DryRun) {
        $detail = if ($Context.Options.Message) { "message: $($Context.Options.Message)" } else { 'keeps the existing message' }
        Complete-Step -Context $Context -Name $stepName -Detail $detail
        return
    }
    $Context.CommitHash = Get-GitOutputOrNull -Arguments @('rev-parse', '--short', 'HEAD') -WorkingDirectory $Context.Repository.Root
    Complete-Step -Context $Context -Name $stepName -Detail $Context.CommitHash
}

function Invoke-BranchPush {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Push branch'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $branch = $Context.TargetBranch
    if ($Context.Options.Force -and $branch -eq $repository.DefaultBranch) {
        Write-LogWarning "Force pushing to the default branch '$branch'."
    }

    $upstreamQuery = '{0}@{{u}}' -f $branch
    $hasUpstream = [bool](Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', $upstreamQuery) -WorkingDirectory $repository.Root)
    $arguments = $GIT_NETWORK_OPTIONS + @('push')
    if ($Context.Options.Force) { $arguments += '--force-with-lease' }
    if (-not $hasUpstream) { $arguments += '--set-upstream' }
    $arguments += @($repository.RemoteName, $branch)

    Invoke-GitNetworkMutation -Context $Context -Arguments $arguments -Operation "Pushing '$branch'" | Out-Null
    if (-not $Context.Options.DryRun) {
        Add-ReportLink -Report $Context.Report -Label 'Branch' -Url "$GITHUB_WEB_BASE_URL/$($repository.Owner)/$($repository.Name)/tree/$branch"
    }
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.RemoteName)/$branch"
}

function Invoke-TagCreation {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create tag'
    Enter-Step -Report $Context.Report -Name $stepName

    $tag = $Context.Options.Tag
    if (Test-GitRefExists -Ref "refs/tags/$tag" -Root $Context.Repository.Root) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "'$tag' already exists, reusing it for the release"
        return
    }

    $tagMessage = if ($Context.Options.Message) { $Context.Options.Message } else { "Release $tag" }
    $tagArguments = @(Get-GitIdentityArguments -Context $Context) + @('tag', '-a', $tag, '-m', $tagMessage)
    Invoke-GitMutation -Context $Context -Arguments $tagArguments -Operation "Creating tag '$tag'" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $tag
}

function Invoke-TagPush {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Push tag'
    Enter-Step -Report $Context.Report -Name $stepName

    $tag = $Context.Options.Tag
    $arguments = $GIT_NETWORK_OPTIONS + @('push', $Context.Repository.RemoteName, "refs/tags/$tag")
    Invoke-GitNetworkMutation -Context $Context -Arguments $arguments -Operation "Pushing tag '$tag'" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $tag
}

function Invoke-PullRequestCreation {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create pull request'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $head = $Context.TargetBranch
    $base = $repository.DefaultBranch

    $existingPullRequest = Find-OpenPullRequest -Context $Context
    if ($existingPullRequest) {
        Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $existingPullRequest.html_url
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "#$($existingPullRequest.number) is already open for '$head'"
        if ($Context.Options.AutoMerge) { Invoke-AutoMergeRequest -Context $Context -PullRequestNumber ([int]$existingPullRequest.number) }
        return
    }

    $requestBody = @{
        title = Resolve-PullRequestTitle -Context $Context
        head  = $head
        base  = $base
        body  = Resolve-PullRequestBody -Context $Context
        draft = [bool]$Context.Options.Draft
    }
    if ($Context.Options.Edit -and -not $Context.Options.DryRun) {
        $edited = Edit-PullRequestText -Title $requestBody.title -Body $requestBody.body
        $requestBody.title = $edited.Title
        $requestBody.body = $edited.Body
    }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $requestBody -Operation 'Creating pull request'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail "$head -> $base"

    if ($Context.Options.AutoMerge) {
        $number = if ($response) { [int]$response.number } else { 0 }
        Invoke-AutoMergeRequest -Context $Context -PullRequestNumber $number
    }
}

function Invoke-AutoMergeRequest {
    param(
        [Parameter(Mandatory)]$Context,
        [int]$PullRequestNumber = 0
    )
    $stepName = 'Enable auto-merge'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $target = if ($PullRequestNumber -gt 0) { "$PullRequestNumber" } else { '<number>' }
    $mergeMethod = Get-EffectiveMergeMethod -Options $Context.Options
    $arguments = @('pr', 'merge', $target, '--auto', "--$mergeMethod", '--repo', "$($repository.Owner)/$($repository.Name)")

    if ($Context.Options.DryRun) {
        Write-LogDryRun ('gh ' + ($arguments -join ' '))
        Complete-Step -Context $Context -Name $stepName -Detail 'auto-merge planned'
        return
    }

    $command = Get-Command gh -CommandType Application -ErrorAction SilentlyContinue
    if (-not $command) {
        if ($PullRequestNumber -gt 0 -and $Context.Token -and $Context.Token.Value) {
            try {
                Enable-AutoMergeWithApi -Context $Context -PullRequestNumber $PullRequestNumber -MergeMethod $mergeMethod
                Complete-Step -Context $Context -Name $stepName -Detail "#$PullRequestNumber merges when required checks pass (through the API)"
            }
            catch {
                Write-LogWarning "Auto-merge was not enabled: $($_.Exception.Message)"
                Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail $_.Exception.Message
            }
            return
        }
        Write-LogWarning "GitHub CLI not found. Enable auto-merge manually: gh $($arguments -join ' ')"
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'gh is not installed'
        return
    }

    $previousToken = $env:GH_TOKEN
    $previousPreference = $ErrorActionPreference
    try {
        if ($Context.Token -and $Context.Token.Value) { $env:GH_TOKEN = $Context.Token.Value }
        $ErrorActionPreference = 'Continue'
        Write-LogDebug ('gh ' + ($arguments -join ' '))
        $lines = @(& $command.Source @arguments 2>&1 | ForEach-Object { "$_" })
        $exitCode = $LASTEXITCODE
    }
    finally {
        $env:GH_TOKEN = $previousToken
        $ErrorActionPreference = $previousPreference
    }

    if ($exitCode -ne 0) {
        $detail = @($lines | Where-Object { $_ } | Select-Object -Last $MAX_ERROR_DETAIL_LINES) -join ' '
        if ($detail.Length -gt 240) { $detail = $detail.Substring(0, 240) + '...' }
        Write-LogWarning "Auto-merge was not enabled: $detail"
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail ($detail.Trim())
        return
    }
    Complete-Step -Context $Context -Name $stepName -Detail "#$PullRequestNumber merges when required checks pass"
}

function Find-OpenPullRequest {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.DryRun) { return $null }

    $repository = $Context.Repository
    $headFilter = [uri]::EscapeDataString("$($repository.Owner):$($Context.TargetBranch)")
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls?state=open&head=$headFilter"
    $openPullRequests = @(Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Looking for an existing pull request')
    return $openPullRequests | Select-Object -First 1
}

function Resolve-PullRequestTitle {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    if ($options.PrTitle) { return $options.PrTitle }
    if ($options.DryRun -and $options.Message) { return ($options.Message -split "`r?`n")[0] }

    $subject = Get-GitOutputOrNull -Arguments @('log', '-1', '--pretty=format:%s') -WorkingDirectory $Context.Repository.Root
    if ($subject) { return $subject }
    throw (New-ToolException -Message 'No pull request title available.' -Hint 'The repository has no commits. Pass -PrTitle.')
}

function Resolve-PullRequestBody {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    if ($options.PrBody) { return $options.PrBody }
    if ($options.DryRun -and $options.Message) { return $options.Message }

    $result = Invoke-GitCommand -Arguments @('log', '-1', '--pretty=format:%B') -WorkingDirectory $Context.Repository.Root
    return ($result.Output -join "`n").Trim()
}

function Invoke-IssueCreation {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create issue'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $requestBody = @{ title = $Context.Options.IssueTitle; body = [string]$Context.Options.IssueBody }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues"
    if (-not $Context.Options.DryRun) {
        $existing = @(Invoke-GitHubApi -Method 'Get' -Endpoint "$endpoint?state=open&per_page=100" -Token $Context.Token.Value -Operation 'Checking for an existing issue' | Where-Object { $null -ne $_ -and [string]$_.title -ieq [string]$Context.Options.IssueTitle }) | Select-Object -First 1
        if ($existing) {
            Add-ReportLink -Report $Context.Report -Label 'Issue' -Url ([string](Get-OptionalProperty -InputObject $existing -Name 'html_url'))
            Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "issue #$($existing.number) already has this title"
            return
        }
    }
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $requestBody -Operation 'Creating issue'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Issue' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail $Context.Options.IssueTitle
}

function Invoke-ReleaseCreation {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create release'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $tag = $Context.Options.Tag
    $requestBody = @{ tag_name = $tag; name = $tag; generate_release_notes = $true; draft = $false; prerelease = $false }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/releases"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $requestBody -Operation 'Creating release'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Release' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail $tag
}

# ---- module: 09-inspect.ps1 ----
# ----------------------------------------------------------------------------
# Inspection (read-only) actions
# ----------------------------------------------------------------------------
function Invoke-InspectWorkflow {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options

    if ($options.Checkout) { Invoke-CheckoutRef -Context $Context }
    elseif ($options.Switch) { Invoke-SwitchRef -Context $Context }
    elseif ($options.Sync) { Invoke-SyncBranch -Context $Context }
    elseif ($options.Log) { Show-CommitLog -Context $Context }
    elseif ($options.Diff) { Show-WorkingDiff -Context $Context }
    elseif ($options.Show) { Show-GitObject -Context $Context }
    elseif ($options.CheckIgnore) { Show-IgnoreMatch -Context $Context }
    elseif ($options.Restore) { Invoke-RestorePaths -Context $Context }
    elseif ($options.Grep) { Show-GrepMatches -Context $Context }
}

function Write-GitOutput {
    param(
        [AllowEmptyCollection()][string[]]$Lines,
        [string]$EmptyMessage = 'No output.'
    )
    $items = @($Lines | Where-Object { $null -ne $_ })
    if ($items.Count -eq 0) {
        Write-Host "  $EmptyMessage" -ForegroundColor DarkGray
        return
    }
    foreach ($line in $items) { Write-Host "  $line" }
}

function Invoke-CheckoutRef {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Check out ref'
    $ref = $Context.Options.Checkout
    Enter-Step -Report $Context.Report -Name $stepName

    Invoke-GitMutation -Context $Context -Arguments @('checkout', $ref) -Operation "Checking out '$ref'" | Out-Null
    $branch = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', '-q', 'HEAD') -WorkingDirectory $Context.Repository.Root
    $detail = if ($branch) { "on '$branch'" } else { 'detached HEAD' }
    Complete-Step -Context $Context -Name $stepName -Detail "$ref ($detail)"
}

function Invoke-SwitchRef {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Switch branch'
    $branch = $Context.Options.Switch
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    if ($branch -eq $repository.CurrentBranch) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "already on '$branch'"
        return
    }

    $existsLocally = Test-GitRefExists -Ref "refs/heads/$branch" -Root $repository.Root
    $existsOnRemote = Test-GitRefExists -Ref "refs/remotes/$($repository.RemoteName)/$branch" -Root $repository.Root
    $arguments = if ($existsLocally -or $existsOnRemote) { @('checkout', $branch) } else { @('checkout', '-b', $branch) }

    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Switching to '$branch'" | Out-Null
    $action = if ($existsLocally -or $existsOnRemote) { 'switched to' } else { 'created' }
    Complete-Step -Context $Context -Name $stepName -Detail "$action '$branch'"
}

function Invoke-SyncBranch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Sync branch'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    if (-not $repository.CurrentBranch) {
        throw (New-ToolException -Message 'HEAD is detached, so there is no branch to sync.' -Hint 'Check out a branch first: .\gh-tool.ps1 -Checkout main')
    }

    $upstream = Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', '--symbolic-full-name', '@{u}') -WorkingDirectory $repository.Root
    Invoke-GitNetworkMutation -Context $Context -Arguments @('fetch', '--prune', '--all') -Operation 'Fetching from every remote' | Out-Null

    if (-not $upstream) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "fetched; '$($repository.CurrentBranch)' has no upstream to fast-forward"
        return
    }

    Invoke-GitNetworkMutation -Context $Context -Arguments @('pull', '--ff-only') -Operation "Fast-forwarding '$($repository.CurrentBranch)'" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.CurrentBranch) up to date with $upstream"
}

function Show-CommitLog {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Show commit log'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $arguments = @('log', '--oneline', '--decorate', "--max-count=$($options.Count)")
    if ($options.Grep) { $arguments += "--grep=$($options.Grep)" }
    if ($options.Path.Count -gt 0) { $arguments += @('--') + $options.Path }

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Reading the commit log'

    Write-Host ''
    foreach ($line in @($result.Output)) {
        $space = $line.IndexOf(' ')
        if ($space -gt 0) {
            Write-Host "  $($line.Substring(0, $space))" -ForegroundColor DarkGray -NoNewline
            Write-Host $line.Substring($space)
        }
        else { Write-Host "  $line" }
    }
    $filter = if ($options.Grep) { " matching '$($options.Grep)'" } else { '' }
    Complete-Step -Context $Context -Name $stepName -Detail "$(@($result.Output).Count) commit(s)$filter"
}

function Resolve-DiffRange {
    param([Parameter(Mandatory)][string]$Value)
    # A bare ref means "what this branch adds on top of it"; a range passes through.
    if ($Value -match '\.\.') { return $Value }
    return "$Value...HEAD"
}

function Show-WorkingDiff {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Show diff'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $arguments = @('diff', '--no-color')
    if ($options.Staged) { $arguments += '--cached' }
    if ($options.Stat) { $arguments += '--stat' }
    if ($options.Between) { $arguments += (Resolve-DiffRange -Value $options.Between) }
    if ($options.Path.Count -gt 0) { $arguments += @('--') + $options.Path }

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Reading the diff'

    Write-Host ''
    Write-GitOutput -Lines $result.Output -EmptyMessage 'No changes.'
    $scope = if ($options.Staged) { 'staged' } elseif ($options.Between) { "vs $($options.Between)" } else { 'working tree' }
    Complete-Step -Context $Context -Name $stepName -Detail "$(@($result.Output).Count) line(s), $scope"
}

function Show-GitObject {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Show object'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $arguments = @('show', '--no-color')
    if ($options.Stat) { $arguments += '--stat' }
    $arguments += $options.Show

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation "Showing '$($options.Show)'"

    Write-Host ''
    Write-GitOutput -Lines $result.Output -EmptyMessage 'Nothing to show.'
    Complete-Step -Context $Context -Name $stepName -Detail $options.Show
}

function Show-IgnoreMatch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Check ignore rules'
    $target = $Context.Options.CheckIgnore
    Enter-Step -Report $Context.Report -Name $stepName

    $result = Invoke-GitCommand -Arguments @('check-ignore', '-v', '--', $target) -WorkingDirectory $Context.Repository.Root
    if ($result.ExitCode -eq 1) {
        Write-Host ''
        Write-LogInfo "'$target' is not ignored by any rule."
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail 'not ignored'
        return
    }
    Confirm-GitSucceeded -Result $result -Operation 'Evaluating ignore rules'

    Write-Host ''
    Write-GitOutput -Lines $result.Output
    Complete-Step -Context $Context -Name $stepName -Detail (@($result.Output)[0])
}

function Show-GrepMatches {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Search tracked files'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $arguments = @('grep', '--line-number', '--no-color', '-e', $options.Grep)
    if ($options.Path.Count -gt 0) { $arguments += @('--') + $options.Path }

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $Context.Repository.Root
    if ($result.ExitCode -eq 1) {
        Write-Host ''
        Write-Host "  No matches for '$($options.Grep)'." -ForegroundColor DarkGray
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail 'no matches'
        return
    }
    Confirm-GitSucceeded -Result $result -Operation 'Searching tracked files'

    Write-Host ''
    Write-GitOutput -Lines $result.Output
    Complete-Step -Context $Context -Name $stepName -Detail "$(@($result.Output).Count) match(es) for '$($options.Grep)'"
}

function Invoke-RestorePaths {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $stepName = if ($options.Staged) { 'Unstage paths' } else { 'Restore paths' }
    Enter-Step -Report $Context.Report -Name $stepName

    if (-not $options.Staged) {
        Confirm-DestructiveAction -Options $options -Description "Restoring $($options.Path.Count) path(s) throws away their uncommitted changes."
    }
    if (-not $options.Staged) { Save-ActionSnapshot -Context $Context -Action 'restore' -IncludeSafetyStash }
    $arguments = if ($options.Staged) { @('restore', '--staged', '--') + $options.Path }
    else { @('restore', '--') + $options.Path }

    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation 'Restoring paths' | Out-Null
    $verb = if ($options.Staged) { 'unstaged' } else { 'restored from HEAD' }
    Complete-Step -Context $Context -Name $stepName -Detail "$($options.Path.Count) path(s) $verb"
}

# ---- module: 10-review.ps1 ----
# ----------------------------------------------------------------------------
# Pull request review (read-mostly, GitHub API)
# ----------------------------------------------------------------------------
function Invoke-ReviewWorkflow {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options

    if ($options.PrStatus) { Show-PullRequestStatus -Context $Context }
    elseif ($options.Checks) { Show-PullRequestChecks -Context $Context }
    elseif ($options.Watch) { Wait-ForPullRequestChecks -Context $Context }
    elseif ($options.Base) { Set-PullRequestBase -Context $Context }
    elseif ($options.UpdateBranch) { Update-PullRequestBranch -Context $Context }
}

function Find-PullRequestByBranch {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Branch
    )
    $repository = $Context.Repository
    $headFilter = [uri]::EscapeDataString("$($repository.Owner):$Branch")
    $base = "repos/$($repository.Owner)/$($repository.Name)/pulls"

    # Open first, because that is the pull request worth acting on. The "all" pass keeps
    # -PrStatus useful for the minute after auto-merge has already landed it.
    foreach ($state in @('open', 'all')) {
        $endpoint = "${base}?state=$state&sort=updated&direction=desc&per_page=$MAX_LISTED_PULL_REQUESTS&head=$headFilter"
        $response = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation "Finding the pull request for '$Branch'"
        # An empty result arrives as an empty array, sometimes still wrapped in one element,
        # so match on the shape of a pull request instead of trusting the count.
        $candidates = @($response | Where-Object { $null -ne $_ -and $_.PSObject.Properties['number'] })
        if ($candidates.Count -gt 0) { return [int]$candidates[0].number }
    }
    return 0
}

function Resolve-PullRequestNumber {
    param([Parameter(Mandatory)]$Context)

    if ($Context.Options.PrNumber -gt 0) { return [int]$Context.Options.PrNumber }

    $branch = $Context.TargetBranch
    if (-not $branch) {
        throw (New-ToolException -Message 'HEAD is detached, so the pull request cannot be inferred from a branch.' -Hint 'Pass -PrNumber <n>.')
    }

    $number = Find-PullRequestByBranch -Context $Context -Branch $branch
    if ($number -eq 0) {
        throw (New-ToolException -Message "No pull request has '$branch' as its head, open or merged." -Hint 'Open one with -Pr, or pass -PrNumber <n>.')
    }
    return $number
}

function Get-PullRequestDetails {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][int]$Number
    )
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$Number"
    return Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation "Reading pull request #$Number"
}

function Get-PullRequestCheckRollup {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Sha
    )
    $repository = $Context.Repository
    $prefix = "repos/$($repository.Owner)/$($repository.Name)/commits/$Sha"
    $checks = [System.Collections.Generic.List[object]]::new()

    $runs = Invoke-GitHubApi -Method 'Get' -Endpoint "$prefix/check-runs?per_page=100" -Token $Context.Token.Value -Operation 'Reading check runs'
    foreach ($run in @(Get-OptionalProperty -InputObject $runs -Name 'check_runs' | Where-Object { $null -ne $_ })) {
        # Only "completed" carries a verdict; queued and in_progress are still running.
        $state = if ("$($run.status)" -ne 'completed') {
            'Pending'
        }
        else {
            switch ("$($run.conclusion)") {
                'success' { 'Success' }
                'skipped' { 'Skipped' }
                'neutral' { 'Neutral' }
                'stale' { 'Neutral' }
                default { 'Failed' }
            }
        }
        $checks.Add([pscustomobject]@{ Name = [string]$run.name; State = $state })
    }

    # Commit statuses come from older CI integrations and live on a different endpoint.
    $status = Invoke-GitHubApi -Method 'Get' -Endpoint "$prefix/status" -Token $Context.Token.Value -Operation 'Reading commit statuses'
    foreach ($entry in @(Get-OptionalProperty -InputObject $status -Name 'statuses' | Where-Object { $null -ne $_ })) {
        $state = switch ("$($entry.state)") {
            'success' { 'Success' }
            'pending' { 'Pending' }
            default { 'Failed' }
        }
        $checks.Add([pscustomobject]@{ Name = [string]$entry.context; State = $state })
    }

    return [pscustomobject]@{
        Checks  = $checks
        Total   = $checks.Count
        Passed  = @($checks | Where-Object { $_.State -in @('Success', 'Skipped', 'Neutral') }).Count
        Pending = @($checks | Where-Object { $_.State -eq 'Pending' }).Count
        Failed  = @($checks | Where-Object { $_.State -eq 'Failed' }).Count
    }
}

function Get-PullRequestStateSummary {
    param([Parameter(Mandatory)]$PullRequest)
    $state = if ($PullRequest.merged) { 'merged' } elseif ($PullRequest.draft) { 'open (draft)' } else { [string]$PullRequest.state }
    $autoMerge = Get-OptionalProperty -InputObject $PullRequest -Name 'auto_merge'
    if ($autoMerge -and -not $PullRequest.merged) { $state += ', auto-merge armed' }
    return $state
}

function Get-PullRequestMergeSummary {
    param([Parameter(Mandatory)]$PullRequest)
    if ($PullRequest.merged) { return 'already merged' }

    $mergeable = Get-OptionalProperty -InputObject $PullRequest -Name 'mergeable'
    if ($false -eq $mergeable) { return 'conflicts with the base branch' }

    $state = [string](Get-OptionalProperty -InputObject $PullRequest -Name 'mergeable_state')
    switch ($state) {
        'clean' { return 'no conflicts, nothing blocking' }
        'dirty' { return 'conflicts with the base branch' }
        'blocked' { return 'blocked by required checks or review' }
        'unstable' { return 'checks failing or still running' }
        'behind' { return "behind its base branch (use -UpdateBranch)" }
        'draft' { return 'draft; not yet ready to merge' }
        'unknown' { return 'not computed yet by GitHub' }
        default { if ($state) { return $state } else { return 'not computed yet by GitHub' } }
    }
}

function Write-PullRequestCheckList {
    param([Parameter(Mandatory)]$Rollup)
    if ($Rollup.Total -eq 0) {
        Write-TreeLine -Text 'no checks reported for this commit' -IsLast $true -Color DarkGray
        return
    }
    foreach ($check in $Rollup.Checks) {
        $color = switch ($check.State) {
            'Success' { 'Green' }
            'Pending' { 'Yellow' }
            'Neutral' { 'DarkGray' }
            'Skipped' { 'DarkGray' }
            default { 'Red' }
        }
        Write-Host ($TREE_INDENT + '  ' + ('{0,-9}{1}' -f $check.State.ToLowerInvariant(), $check.Name)) -ForegroundColor $color
    }
}

function Show-PullRequestStatus {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pull request status'
    Enter-Step -Report $Context.Report -Name $stepName

    $number = Resolve-PullRequestNumber -Context $Context
    $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
    $rollup = Get-PullRequestCheckRollup -Context $Context -Sha $pullRequest.head.sha

    $rows = [System.Collections.Generic.List[object]]::new()
    $rows.Add(@{ Label = 'Title'; Value = [string]$pullRequest.title })
    $rows.Add(@{ Label = 'Branch'; Value = "$($pullRequest.head.ref) -> $($pullRequest.base.ref)" })
    $rows.Add(@{ Label = 'State'; Value = Get-PullRequestStateSummary -PullRequest $pullRequest })
    $rows.Add(@{ Label = 'Mergeable'; Value = Get-PullRequestMergeSummary -PullRequest $pullRequest })
    $rows.Add(@{ Label = 'Checks'; Value = "$($rollup.Passed)/$($rollup.Total) green, $($rollup.Pending) running, $($rollup.Failed) failed" })
    $requested = @(Get-OptionalProperty -InputObject $pullRequest -Name 'requested_reviewers' | Where-Object { $null -ne $_ })
    if ($requested.Count -gt 0) {
        $rows.Add(@{ Label = 'Review'; Value = 'waiting on ' + (($requested | ForEach-Object { $_.login }) -join ', ') })
    }
    $rows.Add(@{ Label = 'Changes'; Value = "+$($pullRequest.additions) -$($pullRequest.deletions) in $($pullRequest.changed_files) file(s)" })

    Write-Host ''
    Write-SectionTitle "Pull Request #$number"
    for ($index = 0; $index -lt $rows.Count; $index++) {
        Write-TreeLine -Text ('{0,-12}{1}' -f $rows[$index].Label, $rows[$index].Value) -IsLast ($index -eq $rows.Count - 1)
    }
    Write-PullRequestCheckList -Rollup $rollup

    Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $pullRequest.html_url
    $detail = "#$number $(Get-PullRequestStateSummary -PullRequest $pullRequest); $($rollup.Passed)/$($rollup.Total) checks green"
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

function Wait-ForPullRequestChecks {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Watch checks'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    if ($options.DryRun) {
        Write-LogDryRun "poll pull request checks every $CHECK_POLL_INTERVAL_SECONDS s for up to $($options.Timeout) s"
        if (Get-Command Set-GhResult -ErrorAction SilentlyContinue) {
            $targetNumber = if ($options.PrNumber -gt 0) { $options.PrNumber } else { $null }
            Set-GhResult -Verb 'pr watch' -Data ([ordered]@{ prNumber = $targetNumber; watched = $false; timeout = $options.Timeout }) -Next 'gh-tool pr --checks'
        }
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Planned' -Detail 'would wait for the checks to finish'
        return
    }

    $number = Resolve-PullRequestNumber -Context $Context
    $deadline = (Get-Date).AddSeconds($options.Timeout)

    while ($true) {
        $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
        $rollup = Get-PullRequestCheckRollup -Context $Context -Sha $pullRequest.head.sha
        Write-LogInfo "#$number $($rollup.Passed)/$($rollup.Total) green, $($rollup.Pending) running, $($rollup.Failed) failed"

        if ($rollup.Pending -eq 0 -or $rollup.Failed -gt 0) { break }
        if ((Get-Date) -ge $deadline) {
            throw (New-ToolException -Message "Pull request #$number still has $($rollup.Pending) check(s) running after $($options.Timeout) s." -Hint 'Re-run -Watch with a larger -Timeout, or open the pull request page.')
        }
        Start-Sleep -Seconds $CHECK_POLL_INTERVAL_SECONDS
    }

    if ($rollup.Failed -gt 0) {
        $names = @($rollup.Checks | Where-Object { $_.State -eq 'Failed' } | ForEach-Object { $_.Name }) -join ', '
        $details = @($names -split ', ')
        throw (New-ToolException -Message "Pull request #$number has $($rollup.Failed) failing check(s)." -Hint 'Fix the failures, push, then watch again.' -Details $details)
    }

    Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $pullRequest.html_url
    if (Get-Command Set-GhResult -ErrorAction SilentlyContinue) {
        Set-GhResult -Verb 'pr watch' -Data ([ordered]@{ prNumber = $number; sha = [string]$pullRequest.head.sha; total = $rollup.Total; passed = $rollup.Passed; pending = $rollup.Pending; failed = $rollup.Failed; merged = [bool]$pullRequest.merged }) -Next "gh-tool pr --checks $number"
    }
    if ($rollup.Total -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "#$number reports no checks"
        return
    }
    $state = if ($pullRequest.merged) { 'merged' } else { 'ready to merge' }
    Complete-Step -Context $Context -Name $stepName -Detail "#$number green ($($rollup.Passed) check(s)), $state"
}

function Set-PullRequestBase {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Re-target pull request'
    $target = $Context.Options.Base
    Enter-Step -Report $Context.Report -Name $stepName

    Confirm-RefNameIsValid -Arguments @('check-ref-format', '--branch', $target) -Description "branch name '$target'" -Context $Context

    $number = Resolve-PullRequestNumber -Context $Context
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$number"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint $endpoint -Body @{ base = $target } -Operation "Re-targeting pull request #$number"

    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $response.html_url }
    $actual = if ($response) { [string]$response.base.ref } else { $target }
    Complete-Step -Context $Context -Name $stepName -Detail "#$number now targets '$actual'"
}

function Update-PullRequestBranch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Update PR branch'
    Enter-Step -Report $Context.Report -Name $stepName

    $number = Resolve-PullRequestNumber -Context $Context
    $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$number/update-branch"

    # expected_head_sha makes the request fail instead of clobbering a newer push.
    $body = @{ expected_head_sha = [string]$pullRequest.head.sha }
    Invoke-GitHubMutation -Context $Context -Method 'Put' -Endpoint $endpoint -Body $body -Operation "Updating pull request #$number from its base" | Out-Null

    Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $pullRequest.html_url
    Complete-Step -Context $Context -Name $stepName -Detail "#$number updated from '$($pullRequest.base.ref)'"
}

# ---- module: 11-status-and-report.ps1 ----
# ----------------------------------------------------------------------------
# Status
# ----------------------------------------------------------------------------
function Show-RepositoryStatus {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Collect status'
    Enter-Step -Report $Context.Report -Name $stepName

    $repository = $Context.Repository
    $rows = @(
        @{ Label = 'Repository'; Value = "$($repository.Owner)/$($repository.Name)" }
        @{ Label = 'Remote'; Value = $repository.RemoteUrl }
        @{ Label = 'Account'; Value = Get-AccountSummary -Context $Context }
        @{ Label = 'Branch'; Value = "$($repository.DisplayBranch) (default: $($repository.DefaultBranch))" }
        @{ Label = 'Working tree'; Value = Get-WorkingTreeSummary -Repository $repository }
        @{ Label = 'Sync'; Value = Get-SyncSummary -Repository $repository }
    )
    $pullRequests = @(Get-OpenPullRequestsForStatus -Context $Context)

    Write-Host ''
    Write-SectionTitle 'Repository Status'
    foreach ($row in $rows) {
        Write-TreeLine -Text ('{0,-13}{1}' -f $row.Label, $row.Value) -IsLast $false
    }
    Write-PullRequestRows -Context $Context -PullRequests $pullRequests
    Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "$($repository.Owner)/$($repository.Name)"
}

function Get-AccountSummary {
    param([Parameter(Mandatory)]$Context)
    $account = $Context.Account
    $token = $Context.Token

    if ($account -and $token -and $token.Kind -eq 'account') {
        $identity = Get-AccountGitIdentity -Account $account
        return "as @$($account.login) ($($account.id), commits as $($identity.Name) <$($identity.Email)>)"
    }
    if ($account) {
        $source = if ($token) { "legacy token from $($token.Source)" } else { 'no token (dry run)' }
        return "$($account.id) selected but has no PAT; $source"
    }
    if ($token) { return "no account selected; legacy token from $($token.Source)" }
    return 'no account selected, no token (dry run)'
}

function Get-WorkingTreeSummary {
    param([Parameter(Mandatory)]$Repository)
    $result = Invoke-GitCommand -Arguments @('status', '--porcelain=v1') -WorkingDirectory $Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Reading working tree status'

    $stagedCount = 0
    $modifiedCount = 0
    $untrackedCount = 0
    foreach ($line in $result.Output) {
        if ($line.StartsWith('??')) { $untrackedCount++; continue }
        if ($line[0] -ne ' ') { $stagedCount++ }
        if ($line[1] -ne ' ') { $modifiedCount++ }
    }
    if ($stagedCount + $modifiedCount + $untrackedCount -eq 0) { return 'clean' }
    return "$stagedCount staged, $modifiedCount modified, $untrackedCount untracked"
}

function Get-SyncSummary {
    param([Parameter(Mandatory)]$Repository)
    $upstream = Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', '@{u}') -WorkingDirectory $Repository.Root
    if (-not $upstream) { return 'no upstream configured' }

    $counts = Get-GitOutputOrNull -Arguments @('rev-list', '--left-right', '--count', '@{u}...HEAD') -WorkingDirectory $Repository.Root
    $fields = $counts -split '\s+'
    return "ahead $($fields[1]), behind $($fields[0]) of $upstream (as of last fetch)"
}

function Get-OpenPullRequestsForStatus {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.DryRun) { return }
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls?state=open&per_page=$MAX_LISTED_PULL_REQUESTS"
    $response = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Listing open pull requests'
    # An empty result is an empty array that Invoke-RestMethod hands back as a single element,
    # so match on the shape of a pull request instead of trusting the pipeline count.
    return @($response | Where-Object { $null -ne $_ -and $_.PSObject.Properties['number'] })
}

function Write-PullRequestRows {
    param(
        [Parameter(Mandatory)]$Context,
        [AllowNull()][object[]]$PullRequests
    )
    if ($Context.Options.DryRun) {
        Write-TreeLine -Text 'Open PRs     skipped (dry run sends no API requests)' -IsLast $true -Color DarkGray
        return
    }
    $countLabel = if ($PullRequests.Count -ge $MAX_LISTED_PULL_REQUESTS) { "$MAX_LISTED_PULL_REQUESTS+" } else { "$($PullRequests.Count)" }
    Write-TreeLine -Text "Open PRs     $countLabel" -IsLast $true
    foreach ($pullRequest in $PullRequests) {
        $line = '#{0} {1} ({2} -> {3})  {4}' -f $pullRequest.number, $pullRequest.title, $pullRequest.head.ref, $pullRequest.base.ref, $pullRequest.html_url
        Write-Host ($TREE_INDENT + '    ' + $line) -ForegroundColor Gray
    }
}

# ----------------------------------------------------------------------------
# Execution report and summary
# ----------------------------------------------------------------------------
function New-ExecutionReport {
    return [pscustomobject]@{
        Steps       = [System.Collections.Generic.List[object]]::new()
        Links       = [System.Collections.Generic.List[object]]::new()
        CurrentStep = 'Initialize'
        ExitCode    = 0
        Quiet       = $false
    }
}

function Enter-Step {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)][string]$Name
    )
    $Report.CurrentStep = $Name
    Write-LogInfo "$Name..."
}

function Add-ReportStep {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][ValidateSet('Success', 'Skipped', 'Failed', 'Planned')][string]$Outcome,
        [string]$Detail = ''
    )
    $Report.Steps.Add([pscustomobject]@{ Name = $Name; Outcome = $Outcome; Detail = $Detail })
}

function Add-ReportLink {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)][string]$Label,
        [Parameter(Mandatory)][string]$Url
    )
    $Report.Links.Add([pscustomobject]@{ Label = $Label; Url = $Url })
}

function Write-StepResult {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][ValidateSet('Success', 'Skipped', 'Planned')][string]$Outcome,
        [string]$Detail = ''
    )
    Add-ReportStep -Report $Report -Name $Name -Outcome $Outcome -Detail $Detail
    $text = if ($Detail) { "$Name - $Detail" } else { $Name }
    switch ($Outcome) {
        'Success' { Write-LogSuccess $text }
        'Skipped' { Write-LogWarning $text }
        'Planned' { Write-LogDryRun $text }
    }
}

function Complete-Step {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Name,
        [string]$Detail = ''
    )
    $outcome = if ($Context.Options.DryRun) { 'Planned' } else { 'Success' }
    Write-StepResult -Report $Context.Report -Name $Name -Outcome $outcome -Detail $Detail
}

function Get-OutcomeStyle {
    param([Parameter(Mandatory)][string]$Outcome)
    switch ($Outcome) {
        'Success' { return @{ Glyph = $GLYPH_SUCCESS; Color = 'Green' } }
        'Failed'  { return @{ Glyph = $GLYPH_FAILURE; Color = 'Red' } }
        'Skipped' { return @{ Glyph = $GLYPH_WARNING; Color = 'Yellow' } }
        'Planned' { return @{ Glyph = $GLYPH_PLANNED; Color = 'Magenta' } }
    }
}

function Get-OverallResultLabel {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)]$Options
    )
    $outcomes = @($Report.Steps | ForEach-Object { $_.Outcome })
    if ($Report.ExitCode -ne 0) { return @{ Text = 'FAILED'; Color = 'Red' } }
    if ($Options.DryRun) { return @{ Text = 'DRY RUN COMPLETE (nothing was changed)'; Color = 'Magenta' } }
    if ($outcomes -contains 'Skipped') { return @{ Text = 'COMPLETED WITH WARNINGS'; Color = 'Yellow' } }
    return @{ Text = 'SUCCESS'; Color = 'Green' }
}

function Write-ExecutionSummary {
    param(
        [Parameter(Mandatory)]$Report,
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)][timespan]$Elapsed
    )
    if ($script:GhStructuredOutput) {
        Write-GhStructuredResult -Report $Report -Options $Options
        return
    }
    if ($Report.Quiet -and $Report.ExitCode -eq 0) {
        Write-GitHubRateLimitSummary -Compact
        return
    }
    Write-Host ''
    Write-SectionTitle 'Execution Summary'

    $steps = @($Report.Steps)
    for ($index = 0; $index -lt $steps.Count; $index++) {
        $step = $steps[$index]
        $style = Get-OutcomeStyle -Outcome $step.Outcome
        $connector = if ($index -eq $steps.Count - 1) { $GLYPH_LAST } else { $GLYPH_BRANCH }
        Write-Host ($TREE_INDENT + $connector + ' ') -ForegroundColor DarkGray -NoNewline
        Write-Host ("{0} {1,-22}" -f $style.Glyph, $step.Name) -ForegroundColor $style.Color -NoNewline
        Write-Host $step.Detail -ForegroundColor Gray
    }

    $links = @($Report.Links)
    if ($links.Count -gt 0) {
        Write-Host ''
        Write-Host 'Links' -ForegroundColor Cyan
        for ($index = 0; $index -lt $links.Count; $index++) {
            Write-TreeLine -Text ('{0,-13}{1}' -f $links[$index].Label, $links[$index].Url) -IsLast ($index -eq $links.Count - 1) -Color White
        }
    }

    $result = Get-OverallResultLabel -Report $Report -Options $Options
    Write-Host ''
    Write-Host 'Result     ' -NoNewline
    Write-Host $result.Text -ForegroundColor $result.Color
    Write-Host ('Duration   {0:N2}s' -f $Elapsed.TotalSeconds)
    Write-GitHubRateLimitSummary
}

# ---- module: 12-git-and-api.ps1 ----
# ----------------------------------------------------------------------------
# Git execution
# ----------------------------------------------------------------------------
function Invoke-GitCommand {
    param(
        [Parameter(Mandatory)][string[]]$Arguments,
        [string]$WorkingDirectory
    )
    $fullArguments = @(if ($WorkingDirectory) { @('-C', $WorkingDirectory) + $Arguments } else { $Arguments })
    Write-LogDebug ('git ' + ($fullArguments -join ' '))

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        # A blank stderr line stringifies to its exception type name on some PowerShell versions, so read the message itself.
        $lines = & git @fullArguments 2>&1 | ForEach-Object { if ($_ -is [System.Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" } }
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    $output = @($lines | Where-Object { $_ -ne '' })
    Write-LogDebug "git exited with code $exitCode"
    return [pscustomobject]@{ ExitCode = $exitCode; Output = $output }
}

function Get-GitOutputOrNull {
    param(
        [Parameter(Mandatory)][string[]]$Arguments,
        [string]$WorkingDirectory
    )
    $result = Invoke-GitCommand -Arguments $Arguments -WorkingDirectory $WorkingDirectory
    if ($result.ExitCode -ne 0 -or $result.Output.Count -eq 0) { return $null }
    return $result.Output[0]
}

function Test-GitRefExists {
    param(
        [Parameter(Mandatory)][string]$Ref,
        [Parameter(Mandatory)][string]$Root
    )
    $result = Invoke-GitCommand -Arguments @('show-ref', '--verify', '--quiet', $Ref) -WorkingDirectory $Root
    return $result.ExitCode -eq 0
}

function Get-GitFailureDiagnosis {
    param([string[]]$Output = @())
    $combinedOutput = $Output -join "`n"
    foreach ($candidate in $GIT_FAILURE_PATTERNS) {
        if ($combinedOutput -match $candidate.Pattern) { return $candidate }
    }
    $lastLine = if ($Output.Count -gt 0) { $Output[-1] } else { 'git produced no output' }
    return @{ Summary = $lastLine; Hint = 'Run again with -VerboseLog to see the full git output.' }
}

function Confirm-GitSucceeded {
    param(
        [Parameter(Mandatory)]$Result,
        [Parameter(Mandatory)][string]$Operation
    )
    if ($Result.ExitCode -eq 0) { return }

    $diagnosis = Get-GitFailureDiagnosis -Output $Result.Output
    $details = @($Result.Output | Select-Object -Last $MAX_ERROR_DETAIL_LINES)
    throw (New-ToolException -Message "$Operation failed: $($diagnosis.Summary)" -Hint $diagnosis.Hint -Details $details)
}

function Invoke-GitMutation {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string[]]$Arguments,
        [Parameter(Mandatory)][string]$Operation
    )
    if ($Context.Options.DryRun) {
        Write-LogDryRun ('git ' + ($Arguments -join ' '))
        return $null
    }
    $result = Invoke-GitCommand -Arguments $Arguments -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation $Operation
    return $result
}

# ----------------------------------------------------------------------------
# GitHub API
# ----------------------------------------------------------------------------
function Invoke-GitHubMutation {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][ValidateSet('Post', 'Patch', 'Put', 'Delete')][string]$Method,
        [Parameter(Mandatory)][string]$Endpoint,
        [object]$Body = $null,
        [Parameter(Mandatory)][string]$Operation
    )
    $hasBody = $null -ne $Body -and -not ($Body -is [hashtable] -and $Body.Count -eq 0) -and -not ($Body -is [string] -and [string]::IsNullOrWhiteSpace($Body))
    if ($Context.Options.DryRun) {
        $bodyText = ''
        if ($hasBody) {
            if ($Body -is [string]) { $bodyText = $Body } else { $bodyText = ($Body | ConvertTo-Json -Depth 10 -Compress) }
        }
        $dryLine = ('{0} {1}/{2} {3}' -f $Method.ToUpper(), $GITHUB_API_BASE_URL, $Endpoint.TrimStart('/'), $bodyText).TrimEnd()
        Write-LogDryRun $dryLine
        return $null
    }
    if (-not $hasBody) { return Invoke-GitHubApi -Method $Method -Endpoint $Endpoint -Token $Context.Token.Value -Operation $Operation }
    return Invoke-GitHubApi -Method $Method -Endpoint $Endpoint -Body $Body -Token $Context.Token.Value -Operation $Operation
}

$script:GhCacheTtl = 0
$script:GhLastError = $null
$script:GhLastErrorHint = $null
$script:GhRateLimitWarned = $false

function Get-GitHubCachePath {
    return (Join-Path $script:ToolDirectoryPath 'gh-tool.cache.json')
}

function Get-GitHubCacheKey {
    param([Parameter(Mandatory)][string]$Endpoint, [Parameter(Mandatory)][string]$Token)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Token)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $hash = [System.BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').Substring(0, 16) }
    finally { $sha.Dispose() }
    return "$hash|$Endpoint"
}

function Read-GitHubCache {
    param([Parameter(Mandatory)][string]$Key)
    if ($script:GhCacheTtl -le 0) { return $null }
    try {
        $path = Get-GitHubCachePath
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
        $all = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
        $entry = Get-OptionalProperty -InputObject $all -Name 'entries'
        if ($null -eq $entry) { return $null }
        $value = Get-OptionalProperty -InputObject $entry -Name $Key
        if ($null -eq $value) { return $null }
        $expires = [double](Get-OptionalProperty -InputObject $value -Name 'expires')
        if ($expires -le [double][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()) { return $null }
        return [string](Get-OptionalProperty -InputObject $value -Name 'content')
    }
    catch { return $null }
}

function Save-GitHubCache {
    param([Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][AllowEmptyString()][string]$Content)
    if ($script:GhCacheTtl -le 0) { return }
    try {
        $path = Get-GitHubCachePath
        $entries = @{}
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            try {
                $existing = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
                $existingEntries = Get-OptionalProperty -InputObject $existing -Name 'entries'
                if ($existingEntries) {
                    foreach ($property in $existingEntries.PSObject.Properties) { $entries[$property.Name] = $property.Value }
                }
            }
            catch { }
        }
        $now = [double][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        $keep = @{}
        foreach ($name in $entries.Keys) {
            $entry = $entries[$name]
            $expires = [double](Get-OptionalProperty -InputObject $entry -Name 'expires')
            if ($expires -gt $now -and $name -ne $Key) { $keep[$name] = $entry }
            if ($keep.Count -ge 100) { break }
        }
        $keep[$Key] = @{ expires = ($now + [double]$script:GhCacheTtl); content = $Content }
        $json = (@{ version = 1; entries = $keep } | ConvertTo-Json -Depth 5)
        [System.IO.File]::WriteAllText($path, $json, [System.Text.UTF8Encoding]::new($false))
    }
    catch { }
}

$script:GitHubRateLimit = $null

function Get-ResponseHeaderValues {
    param(
        [AllowNull()]$Response,
        [Parameter(Mandatory)][string]$Name
    )
    if ($null -eq $Response) { return @() }
    try {
        $headers = $Response.Headers
        if ($null -eq $headers) { return @() }
        $value = $headers[$Name]
    }
    catch { return @() }
    if ($null -eq $value) { return @() }
    if ($value -is [string]) { return @($value) }
    if ($value -is [System.Collections.IEnumerable]) { return @($value | ForEach-Object { [string]$_ }) }
    return @([string]$value)
}

function Update-GitHubRateLimit {
    param([AllowNull()]$Response)
    if ($null -eq $Response) { return }
    $remainingValues = @(Get-ResponseHeaderValues -Response $Response -Name 'x-ratelimit-remaining')
    $limitValues = @(Get-ResponseHeaderValues -Response $Response -Name 'x-ratelimit-limit')
    if ($remainingValues.Count -eq 0 -or $limitValues.Count -eq 0) { return }
    $remaining = 0
    $limit = 0
    if (-not [int]::TryParse([string]$remainingValues[0], [ref]$remaining)) { return }
    if (-not [int]::TryParse([string]$limitValues[0], [ref]$limit)) { return }
    $resetValues = @(Get-ResponseHeaderValues -Response $Response -Name 'x-ratelimit-reset')
    $script:GitHubRateLimit = [pscustomobject]@{
        Remaining = $remaining
        Limit     = $limit
        Reset     = [string]($resetValues | Select-Object -First 1)
    }
    if ($limit -gt 0 -and ($remaining / [double]$limit) -lt 0.10 -and -not $script:GhRateLimitWarned) {
        $script:GhRateLimitWarned = $true
        Write-LogWarning "GitHub API rate limit is low: $remaining/$limit remaining."
    }
}

function Get-GitHubRateLimitText {
    if ($null -eq $script:GitHubRateLimit) { return '' }
    return ('[{0}/{1}]' -f $script:GitHubRateLimit.Remaining, $script:GitHubRateLimit.Limit)
}

function Write-GitHubRateLimitSummary {
    param([switch]$Compact)
    $text = Get-GitHubRateLimitText
    if (-not $text) { return }
    if ($Compact) { Write-Host $text -ForegroundColor DarkGray }
    else { Write-Host ('Rate       {0}' -f $text) -ForegroundColor DarkGray }
}

function Invoke-GitHubApi {
    param(
        [Parameter(Mandatory)][ValidateSet('Get', 'Post', 'Patch', 'Put', 'Delete')][string]$Method,
        [Parameter(Mandatory)][string]$Endpoint,
        [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][string]$Operation,
        [object]$Body = $null
    )
    $cleanEndpoint = $Endpoint.TrimStart('/')
    $cacheKey = $null
    if ($Method -eq 'Get' -and $script:GhCacheTtl -gt 0) {
        $cacheKey = Get-GitHubCacheKey -Endpoint $cleanEndpoint -Token $Token
        $cached = Read-GitHubCache -Key $cacheKey
        if ($null -ne $cached -and $cached -ne '') {
            Write-LogDebug "cache hit GET $cleanEndpoint"
            return ($cached | ConvertFrom-Json)
        }
    }
    $request = @{
        Method          = $Method
        Uri             = "$GITHUB_API_BASE_URL/$cleanEndpoint"
        TimeoutSec      = $GITHUB_API_TIMEOUT_SECONDS
        ErrorAction     = 'Stop'
        UseBasicParsing = $true
        Headers         = @{
            Authorization          = "Bearer $Token"
            Accept                 = 'application/vnd.github+json'
            'User-Agent'           = $USER_AGENT
            'X-GitHub-Api-Version' = $GITHUB_API_VERSION
        }
    }
    $hasBody = $null -ne $Body -and -not ($Body -is [hashtable] -and $Body.Count -eq 0) -and -not ($Body -is [string] -and [string]::IsNullOrWhiteSpace($Body))
    if ($hasBody) {
        $bodyText = if ($Body -is [string]) { $Body } else { $Body | ConvertTo-Json -Depth 10 -Compress }
        $request.Body = [System.Text.Encoding]::UTF8.GetBytes($bodyText)
        $request.ContentType = 'application/json; charset=utf-8'
    }

    Write-LogDebug "$($Method.ToUpper()) $($request.Uri)"
    # Reads are safe to repeat, so a dropped connection, rate limit, or 5xx gets a short backoff.
    $maxAttempts = if ($Method -eq 'Get') { $GITHUB_API_MAX_ATTEMPTS } else { 1 }
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        try {
            $response = Invoke-WebRequest @request
            Update-GitHubRateLimit -Response $response
            $content = [string]$response.Content
            if ([string]::IsNullOrWhiteSpace($content)) { return $null }
            if ($cacheKey) { Save-GitHubCache -Key $cacheKey -Content $content }
            return ($content | ConvertFrom-Json)
        }
        catch {
            $errorResponse = Get-OptionalProperty -InputObject $_.Exception -Name 'Response'
            if ($errorResponse) { Update-GitHubRateLimit -Response $errorResponse }
            $statusCode = Get-HttpStatusCode -Exception $_.Exception
            $isTransient = $statusCode -in @(0, 429, 500, 502, 503, 504)
            if (-not $isTransient -or $attempt -eq $maxAttempts) {
                throw (ConvertTo-GitHubApiException -ErrorRecord $_ -Operation $Operation)
            }
            $delaySeconds = $GITHUB_API_RETRY_BASE_SECONDS * [math]::Pow(2, $attempt - 1)
            Write-LogDebug "$Operation hit status $statusCode; retrying in ${delaySeconds}s ($attempt/$maxAttempts)"
            Start-Sleep -Seconds $delaySeconds
        }
    }
}

function Get-OptionalProperty {
    param(
        [Parameter(Mandatory)][AllowNull()]$InputObject,
        [Parameter(Mandatory)][string]$Name
    )
    if ($null -eq $InputObject) { return $null }
    $property = $InputObject.PSObject.Properties[$Name]
    if ($property) { return $property.Value }
    return $null
}

function Get-HttpStatusCode {
    param([Parameter(Mandatory)][System.Exception]$Exception)
    $response = Get-OptionalProperty -InputObject $Exception -Name 'Response'
    if ($null -eq $response) { return 0 }
    return [int]$response.StatusCode
}

function Get-ApiErrorMessage {
    param([Parameter(Mandatory)][System.Management.Automation.ErrorRecord]$ErrorRecord)
    $rawBody = if ($ErrorRecord.ErrorDetails) { $ErrorRecord.ErrorDetails.Message } else { $null }
    if (-not $rawBody) { return $ErrorRecord.Exception.Message }

    try { $parsed = $rawBody | ConvertFrom-Json }
    catch { return $rawBody }

    $messages = [System.Collections.Generic.List[string]]::new()
    $topLevelMessage = Get-OptionalProperty -InputObject $parsed -Name 'message'
    if ($topLevelMessage) { $messages.Add([string]$topLevelMessage) }
    $apiErrors = @(Get-OptionalProperty -InputObject $parsed -Name 'errors') | Where-Object { $null -ne $_ }
    foreach ($apiError in $apiErrors) {
        if ($apiError -is [string]) { $messages.Add($apiError); continue }
        $errorMessage = Get-OptionalProperty -InputObject $apiError -Name 'message'
        $errorCode = Get-OptionalProperty -InputObject $apiError -Name 'code'
        $errorField = Get-OptionalProperty -InputObject $apiError -Name 'field'
        if ($errorMessage) { $messages.Add([string]$errorMessage) }
        elseif ($errorCode) { $messages.Add("$errorField $errorCode".Trim()) }
    }
    if ($messages.Count -eq 0) { return $rawBody }
    return $messages -join '; '
}

function ConvertTo-GitHubApiException {
    param(
        [Parameter(Mandatory)][System.Management.Automation.ErrorRecord]$ErrorRecord,
        [Parameter(Mandatory)][string]$Operation
    )
    $statusCode = Get-HttpStatusCode -Exception $ErrorRecord.Exception
    $apiMessage = Get-ApiErrorMessage -ErrorRecord $ErrorRecord

    switch ($statusCode) {
        0 {
            $summary = 'Network failure or timeout reaching api.github.com'
            $hint = 'Check the network connection, proxy, and VPN, then retry.'
        }
        401 {
            $summary = "GitHub rejected the token (401): $apiMessage"
            $hint = "The token is invalid, expired, or revoked. Create a new one at https://github.com/settings/tokens and update $TOKEN_VARIABLE_NAME."
        }
        403 {
            $summary = "Forbidden (403): $apiMessage"
            $hint = 'The token lacks permission (classic: repo scope; fine-grained: Contents, Pull requests, Issues write), needs SSO authorization, or the rate limit was reached.'
        }
        404 {
            $summary = "Not found (404): $apiMessage"
            $hint = 'The repository does not exist, or the token cannot see it. Private repositories need a token with access.'
        }
        422 {
            $summary = "Validation failed (422): $apiMessage"
            $hint = 'Check that the branch is pushed and has commits ahead of the base branch, and that the item does not already exist.'
        }
        429 {
            $summary = "Rate limited (429): $apiMessage"
            $hint = 'Wait a few minutes before retrying.'
        }
        default {
            $summary = "HTTP $statusCode`: $apiMessage"
            $hint = 'Retry later. If the problem persists, check https://www.githubstatus.com.'
        }
    }
    return New-ToolException -Message "$Operation failed: $summary" -Hint $hint
}

# ---- module: 13-support-safety.ps1 ----
# ----------------------------------------------------------------------------
# Support: state file, settings, token encryption, confirmations, secret scan, smart defaults
# ----------------------------------------------------------------------------
function Get-ToolDirectory {
    if ($script:ToolDirectoryPath) { return $script:ToolDirectoryPath }
    if ($script:ToolEntryPath) { return (Split-Path -Parent -LiteralPath $script:ToolEntryPath) }
    return (Get-Location).ProviderPath
}

function Get-ToolStatePath {
    return (Join-Path (Get-ToolDirectory) $STATE_FILE_NAME)
}

function ConvertTo-PlainTable {
    param([AllowNull()]$InputObject)
    $table = @{}
    if ($null -eq $InputObject) { return $table }
    foreach ($property in $InputObject.PSObject.Properties) { $table[$property.Name] = $property.Value }
    return $table
}

function Read-ToolState {
    $state = @{ pins = @{}; settings = @{}; branchCache = @{}; trustedChecks = @{} }
    $path = Get-ToolStatePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $state }

    try {
        $parsed = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
        foreach ($section in @('pins', 'settings', 'branchCache', 'trustedChecks')) {
            $state[$section] = ConvertTo-PlainTable -InputObject (Get-OptionalProperty -InputObject $parsed -Name $section)
        }
    }
    catch {
        Write-LogWarning "Ignoring unreadable ${STATE_FILE_NAME}: $($_.Exception.Message)"
    }
    return $state
}

function Save-ToolState {
    param([Parameter(Mandatory)][hashtable]$State)
    $path = Get-ToolStatePath
    $document = [ordered]@{
        version     = 1
        pins        = $State.pins
        settings    = $State.settings
        branchCache = $State.branchCache
        trustedChecks = $State.trustedChecks
    }
    $tempPath = "$path.tmp"
    [System.IO.File]::WriteAllText($tempPath, (($document | ConvertTo-Json -Depth 6) + [Environment]::NewLine), [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $tempPath -Destination $path -Force
}

function Get-ToolSetting {
    param([Parameter(Mandatory)][string]$Name)
    $state = Read-ToolState
    if ($state.settings.ContainsKey($Name) -and "$($state.settings[$Name])") { return [string]$state.settings[$Name] }
    return [string]$TOOL_SETTING_DEFAULTS[$Name]
}

function Get-EffectiveMergeMethod {
    param([Parameter(Mandatory)]$Options)
    if ($Options.MergeMethod) { return [string]$Options.MergeMethod }
    $repositoryChoice = [string](Get-RepositoryConfigValue -Name 'mergeMethod')
    if ($repositoryChoice -in @('merge', 'squash', 'rebase')) { return $repositoryChoice }
    $configured = Get-ToolSetting -Name 'mergeMethod'
    if ($configured -in @('merge', 'squash', 'rebase')) { return $configured }
    return 'merge'
}

function Get-ProtectedBranchNames {
    param([Parameter(Mandatory)]$Repository)
    $names = [System.Collections.Generic.List[string]]::new()
    $repositoryBranches = Get-RepositoryConfigValue -Name 'protectedBranches'
    $configuredBranches = if ($repositoryBranches) { @($repositoryBranches) -join ',' } else { Get-ToolSetting -Name 'protectedBranches' }
    foreach ($name in ($configuredBranches -split '[,\s]+')) {
        if ($name) { $names.Add($name) }
    }
    if ($Repository.DefaultBranch -and -not $names.Contains($Repository.DefaultBranch)) { $names.Add($Repository.DefaultBranch) }
    return @($names)
}

function Get-RepositoryKey {
    param([Parameter(Mandatory)]$Repository)
    if ($Repository.Owner -and $Repository.Name) { return ('{0}/{1}' -f $Repository.Owner, $Repository.Name).ToLowerInvariant() }
    if ($Repository.Root) { return ([string]$Repository.Root).ToLowerInvariant() }
    return $null
}

function Find-AccountForRepositoryOwner {
    param(
        [AllowNull()]$Config,
        [AllowNull()][AllowEmptyString()][string]$Owner
    )
    if ($null -eq $Config -or [string]::IsNullOrWhiteSpace($Owner)) { return $null }
    $wanted = $Owner.ToLowerInvariant()
    return (@($Config.Accounts | Where-Object {
                ([string]$_.id).ToLowerInvariant() -eq $wanted -or ([string]$_.login).ToLowerInvariant() -eq $wanted
            }) | Select-Object -First 1)
}

function Resolve-RequestedAccountId {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Repository
    )
    if ($Options.Account) { return [string]$Options.Account }

    $key = Get-RepositoryKey -Repository $Repository
    $state = if ($key) { Read-ToolState } else { $null }
    if ($key -and $state.pins.ContainsKey($key)) {
        $pinned = [string]$state.pins[$key]
        $config = Get-AccountsConfig
        if (-not $config -or @($config.Accounts | Where-Object { $_.id -eq $pinned }).Count -eq 0) {
            Write-LogWarning "This repository is pinned to account '$pinned', which no longer exists. Unpin with: ap none"
            return $null
        }
        Write-LogDebug "Using the account '$pinned' pinned to $key"
        return $pinned
    }

    $config = Get-AccountsConfig
    $ownerAccount = Find-AccountForRepositoryOwner -Config $config -Owner ([string]$Repository.Owner)
    if ($ownerAccount) {
        $defaultId = if ($config) { [string]$config.Default } else { '' }
        if (-not $defaultId -or $defaultId -ne [string]$ownerAccount.id) {
            Write-LogInfo "Using account '$($ownerAccount.id)' because it matches repository owner '$($Repository.Owner)'."
        }
        return [string]$ownerAccount.id
    }
    if ($config -and $config.Default -and $Repository.Owner) {
        $defaultAccount = @($config.Accounts | Where-Object { $_.id -eq $config.Default }) | Select-Object -First 1
        if ($defaultAccount) {
            $owner = ([string]$Repository.Owner).ToLowerInvariant()
            $identities = @(([string]$defaultAccount.id).ToLowerInvariant(), ([string]$defaultAccount.login).ToLowerInvariant())
            if ($identities -notcontains $owner) {
                Write-LogWarning "Repository owner '$($Repository.Owner)' does not match active account '$($defaultAccount.id)'; pass -Account <id> or pin with 'ap <id>' if this repo needs another account."
            }
        }
    }
    return $null
}

# --- token encryption (Windows DPAPI: only the same Windows user on the same machine can decrypt) ---
function Protect-StoredToken {
    param([AllowEmptyString()][string]$Token)
    if ([string]::IsNullOrEmpty($Token)) { return '' }
    if ($Token.StartsWith($TOKEN_ENCRYPTED_PREFIX)) { return $Token }
    if (-not (Test-IsWindowsPlatform)) { return $Token }
    try {
        $secure = ConvertTo-SecureString -String $Token -AsPlainText -Force
        return $TOKEN_ENCRYPTED_PREFIX + (ConvertFrom-SecureString -SecureString $secure)
    }
    catch {
        Write-LogWarning "A token could not be encrypted, so it stays in plain text: $($_.Exception.Message)"
        return $Token
    }
}

function Unprotect-StoredToken {
    param([AllowEmptyString()][string]$Stored)
    if ([string]::IsNullOrEmpty($Stored) -or -not $Stored.StartsWith($TOKEN_ENCRYPTED_PREFIX)) { return $Stored }
    if (-not (Test-IsWindowsPlatform)) {
        throw (New-ToolException -Message 'A stored PAT is Windows-encrypted and cannot be read on this platform.' -Hint 'Re-enter it here with: at <id>')
    }
    $pointer = [IntPtr]::Zero
    try {
        $secure = ConvertTo-SecureString -String $Stored.Substring($TOKEN_ENCRYPTED_PREFIX.Length)
        $pointer = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
        return [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)
    }
    catch {
        throw (New-ToolException -Message 'A stored PAT could not be decrypted.' -Hint 'It was encrypted by another Windows user or machine. Re-enter it with: at <id>' -Details @($_.Exception.Message))
    }
    finally {
        if ($pointer -ne [IntPtr]::Zero) { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
    }
}

# --- confirmations ---
function Confirm-DestructiveAction {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)][string]$Description,
        [string]$ConfirmationText = 'yes'
    )
    if ($Options.DryRun -or $Options.Yes) { return }

    if (-not (Test-CanPromptUser)) {
        throw (New-ToolException -Message "Confirmation needed: $Description" -Hint 'Run it again with --yes to confirm without a prompt.')
    }
    Write-LogWarning $Description
    $answer = Read-Host "Type '$ConfirmationText' to continue"
    if ($answer.Trim() -ne $ConfirmationText) {
        throw (New-ToolException -Message 'Cancelled. Nothing was changed.')
    }
}

# --- secret scan ---
$SECRET_CONTENT_RULES = @(
    @{ Name = 'GitHub token';        Pattern = '\bgh[pousr]_[A-Za-z0-9]{30,}\b' }
    @{ Name = 'GitHub fine-grained token'; Pattern = '\bgithub_pat_[A-Za-z0-9_]{22,}\b' }
    @{ Name = 'AWS access key id';   Pattern = '\b(?:AKIA|ASIA)[0-9A-Z]{16}\b' }
    @{ Name = 'Private key block';   Pattern = '-----BEGIN (?:RSA |EC |DSA |OPENSSH |PGP |ENCRYPTED )?PRIVATE KEY' }
    @{ Name = 'Slack token';         Pattern = '\bxox[abposr]-[A-Za-z0-9-]{10,}\b' }
    @{ Name = 'Google API key';      Pattern = '\bAIza[0-9A-Za-z_-]{35}\b' }
    @{ Name = 'Stripe live key';     Pattern = '\b[sr]k_live_[0-9A-Za-z]{16,}\b' }
    @{ Name = 'npm token';           Pattern = '\bnpm_[A-Za-z0-9]{36}\b' }
)
$SECRET_ASSIGNMENT_PATTERN = '(?i)\b(?:api[_-]?key|secret|token|passwd|password|private[_-]?key)\b["'']?\s*[:=]\s*["''](?<value>[^"''\s]{20,})["'']'
$SECRET_PLACEHOLDER_PATTERN = '(?i)example|your|xxxx|changeme|placeholder|sample|dummy|\*\*\*|<.+>|\$\{|%\w+%'
$SECRET_PATH_RULES = @(
    @{ Name = 'environment file';   Pattern = '(^|/)\.env(\.[^/]+)?$'; Exempt = '\.(example|sample|template|dist)$' }
    @{ Name = 'gh-tool account file'; Pattern = '(^|/)gh-accounts\.json$'; Exempt = $null }
    @{ Name = 'gh-tool account backup'; Pattern = '(^|/)gh-accounts\.backup\.json$'; Exempt = $null }
    @{ Name = 'private key file';   Pattern = '(^|/)(id_rsa|id_ed25519|id_ecdsa)$|\.(pem|pfx|p12|key)$'; Exempt = $null }
)

function Format-SecretSnippet {
    param([Parameter(Mandatory)][string]$Value)
    if ($Value.Length -le 8) { return '********' }
    return $Value.Substring(0, 4) + '****' + $Value.Substring($Value.Length - 2)
}

function Test-LooksLikeRealSecretValue {
    param([Parameter(Mandatory)][string]$Value)
    if ($Value -match $SECRET_PLACEHOLDER_PATTERN) { return $false }
    return ($Value -match '[A-Za-z]') -and ($Value -match '[0-9]')
}

function Find-SecretsInLine {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Line)
    $found = [System.Collections.Generic.List[object]]::new()
    foreach ($rule in $SECRET_CONTENT_RULES) {
        $match = [regex]::Match($Line, $rule.Pattern)
        if ($match.Success) { $found.Add(@{ Rule = $rule.Name; Snippet = Format-SecretSnippet -Value $match.Value }) }
    }
    $assignment = [regex]::Match($Line, $SECRET_ASSIGNMENT_PATTERN)
    if ($assignment.Success -and (Test-LooksLikeRealSecretValue -Value $assignment.Groups['value'].Value)) {
        $found.Add(@{ Rule = 'Hard-coded credential'; Snippet = Format-SecretSnippet -Value $assignment.Groups['value'].Value })
    }
    return @($found)
}

function Find-SecretsInDiff {
    param([AllowEmptyCollection()][string[]]$DiffLines = @())
    $findings = [System.Collections.Generic.List[object]]::new()
    $currentFile = ''
    $lineNumber = 0
    foreach ($line in @($DiffLines)) {
        if ($line.StartsWith('+++ ')) {
            $currentFile = ($line.Substring(4) -replace '^b/', '').Trim('"')
            continue
        }
        if ($line -match '^@@ -\d+(?:,\d+)? \+(\d+)') { $lineNumber = [int]$Matches[1] - 1; continue }
        if ($line.StartsWith('+')) {
            $lineNumber++
            foreach ($hit in (Find-SecretsInLine -Line $line.Substring(1))) {
                $findings.Add([pscustomobject]@{ File = $currentFile; Line = $lineNumber; Rule = $hit.Rule; Snippet = $hit.Snippet })
            }
        }
        elseif (-not $line.StartsWith('-')) { $lineNumber++ }
    }
    return @($findings)
}

function Find-SecretPaths {
    param([AllowEmptyCollection()][string[]]$Paths = @())
    $findings = [System.Collections.Generic.List[object]]::new()
    foreach ($path in @($Paths)) {
        if (-not $path) { continue }
        $normalized = $path -replace '\\', '/'
        foreach ($rule in $SECRET_PATH_RULES) {
            if ($normalized -notmatch $rule.Pattern) { continue }
            if ($rule.Exempt -and $normalized -match $rule.Exempt) { continue }
            $findings.Add([pscustomobject]@{ File = $normalized; Line = 0; Rule = "$($rule.Name) staged"; Snippet = '' })
        }
    }
    return @($findings)
}

function Get-SecretFindings {
    param(
        [Parameter(Mandatory)]$Context,
        [ValidateSet('staged', 'worktree')][string]$Mode = 'staged'
    )
    $root = $Context.Repository.Root
    $findings = [System.Collections.Generic.List[object]]::new()

    if ($Mode -eq 'staged') {
        $paths = (Invoke-GitCommand -Arguments @('diff', '--cached', '--name-only', '--diff-filter=ACMR') -WorkingDirectory $root).Output
        $diff = (Invoke-GitCommand -Arguments @('diff', '--cached', '-U0', '--no-color', '--no-ext-diff') -WorkingDirectory $root).Output
    }
    else {
        $hasHead = (Invoke-GitCommand -Arguments @('rev-parse', '--verify', '--quiet', 'HEAD') -WorkingDirectory $root).ExitCode -eq 0
        $headRef = if ($hasHead) { 'HEAD' } else { '4b825dc642cb6eb9a060e54bf8d69288fbee4904' }
        $tracked = (Invoke-GitCommand -Arguments @('diff', '--name-only', $headRef) -WorkingDirectory $root).Output
        $untracked = (Invoke-GitCommand -Arguments @('ls-files', '--others', '--exclude-standard') -WorkingDirectory $root).Output
        $paths = @($tracked) + @($untracked)
        $diff = (Invoke-GitCommand -Arguments @('diff', $headRef, '-U0', '--no-color', '--no-ext-diff') -WorkingDirectory $root).Output
        foreach ($file in @($untracked)) {
            $fullPath = Join-Path $root $file
            $info = Get-Item -LiteralPath $fullPath -ErrorAction SilentlyContinue
            if (-not $info -or $info.PSIsContainer -or $info.Length -gt 1MB) { continue }
            $lineNumber = 0
            foreach ($text in [System.IO.File]::ReadLines($fullPath)) {
                $lineNumber++
                foreach ($hit in (Find-SecretsInLine -Line $text)) {
                    $findings.Add([pscustomobject]@{ File = $file; Line = $lineNumber; Rule = $hit.Rule; Snippet = $hit.Snippet })
                }
            }
        }
    }
    foreach ($item in (Find-SecretPaths -Paths @($paths))) { $findings.Add($item) }
    foreach ($item in (Find-SecretsInDiff -DiffLines @($diff))) { $findings.Add($item) }
    return @($findings)
}

function Confirm-NoSecretsStaged {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.DryRun) { return }

    $findings = @(Get-SecretFindings -Context $Context -Mode 'staged')
    if ($findings.Count -eq 0) { return }

    $details = @($findings | Select-Object -First 8 | ForEach-Object {
            $where = if ($_.Line -gt 0) { "$($_.File):$($_.Line)" } else { $_.File }
            "$where  $($_.Rule) $($_.Snippet)".TrimEnd()
        })
    if ($Context.Options.AllowSecrets) {
        Write-LogWarning "Committing despite $($findings.Count) possible secret(s) because of --allow-secrets."
        return
    }
    throw (New-ToolException -Message "Possible secret(s) staged ($($findings.Count)). The commit was not made." -Hint 'Remove them (unstage with: us <file>), or add --allow-secrets if they are fake. Rotate any real token that was exposed.' -Details $details)
}

# --- smart defaults: commit message, type, branch name ---
$AUTO_TYPE_RULES = @(
    @{ Type = 'fix';      Words = 'fix|fixes|fixed|bug|bugfix|hotfix|patch|resolve|resolves|repair' }
    @{ Type = 'feat';     Words = 'add|adds|added|new|create|implement|introduce|feature|support' }
    @{ Type = 'docs';     Words = 'doc|docs|document|readme|changelog' }
    @{ Type = 'test';     Words = 'test|tests|testing|spec|specs' }
    @{ Type = 'refactor'; Words = 'refactor|restructure|rename|move|simplify|cleanup|clean|tidy|extract|reorganize' }
    @{ Type = 'perf';     Words = 'perf|optimize|optimise|speed|faster' }
    @{ Type = 'style';    Words = 'style|format|lint|prettify|whitespace' }
    @{ Type = 'build';    Words = 'build|bump|upgrade|deps|dependency|dependencies|package' }
    @{ Type = 'ci';       Words = 'ci|workflow|workflows|pipeline|actions' }
    @{ Type = 'revert';   Words = 'revert|rollback' }
    @{ Type = 'chore';    Words = 'chore|update|updates|change|tweak|adjust|misc|wip|remove|delete|drop' }
)

function Get-InferredCommitType {
    param([AllowEmptyString()][string]$Message = '')
    $firstWord = (($Message.Trim() -split '\s+')[0]).ToLowerInvariant() -replace '[^a-z]', ''
    if (-not $firstWord) { return $null }
    foreach ($rule in $AUTO_TYPE_RULES) {
        if ($firstWord -match "^(?:$($rule.Words))$") { return $rule.Type }
    }
    return $null
}

function Get-InferredCommitTypeFromPaths {
    param([AllowEmptyCollection()][string[]]$Paths = @())
    $items = @($Paths | Where-Object { $_ } | ForEach-Object { ($_ -replace '\\', '/').ToLowerInvariant() })
    if ($items.Count -eq 0) { return $null }
    if (@($items | Where-Object { $_ -notmatch '\.(md|markdown|txt|rst)$|^docs?/' }).Count -eq 0) { return 'docs' }
    if (@($items | Where-Object { $_ -notmatch '(^|/)(tests?|__tests__|spec)/|\.(test|spec)\.' }).Count -eq 0) { return 'test' }
    if (@($items | Where-Object { $_ -notmatch '^\.github/workflows/' }).Count -eq 0) { return 'ci' }
    if (@($items | Where-Object { $_ -notmatch '(^|/)(package(-lock)?\.json|yarn\.lock|pnpm-lock\.yaml|requirements\.txt|go\.(mod|sum)|cargo\.(toml|lock))$' }).Count -eq 0) { return 'build' }
    return $null
}

function Remove-RedundantTypeWord {
    param(
        [Parameter(Mandatory)][string]$Subject,
        [Parameter(Mandatory)][string]$Type
    )
    $stripped = $Subject -replace "(?i)^$([regex]::Escape($Type))(?:s|es|ed)?\s+", ''
    if ($stripped -and $stripped -ne $Subject) { return $stripped }
    return $Subject
}

function Test-MessageHasConventionalType {
    param([AllowEmptyString()][string]$Message = '')
    $headline = ($Message -split "`r?`n")[0]
    if ($headline -notmatch $CONVENTIONAL_SUBJECT_PATTERN) { return $false }
    try { Resolve-CommitType -Value $Matches['type'] | Out-Null; return $true }
    catch { return $false }
}

function Resolve-AutomaticMessage {
    param([Parameter(Mandatory)]$Options)
    if (-not $Options.AutoMessage -or $Options.Message -or $Options.Amend) { return }
    if ((Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree')) -ne 'true') { return }

    $result = Invoke-GitCommand -Arguments @('status', '--porcelain=v1')
    $entries = @(ConvertFrom-PorcelainEntries -Lines @($result.Output))
    if ($entries.Count -eq 0) {
        throw (New-ToolException -Message 'Nothing to commit: the working tree is clean.')
    }

    $suggestion = Get-SuggestedCommitMessage -Entries $entries
    $root = Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel')
    $latest = if ($root) { Get-LatestVersionNumber -Root $root } else { $null }
    $versionText = if ($latest) { [string]$latest.Full } else { '0.0.1' }
    $Options.Message = "$($suggestion.Message)`n`nv$versionText`n`nwhy:`n- record the current working tree changes"
    if ($suggestion.Scope -and -not $Options.Scope -and $Options.AutoType) { $Options.Scope = $suggestion.Scope }
}

function New-BranchNameFromMessage {
    param([Parameter(Mandatory)][string]$Message)
    $subject = ($Message -split "`r?`n")[0]
    $type = 'chore'
    $text = $subject
    if ($subject -match $CONVENTIONAL_SUBJECT_PATTERN) {
        $matchedType = $Matches['type']
        $matchedSubject = $Matches['subject']
        try { $type = Resolve-CommitType -Value $matchedType; $text = $matchedSubject }
        catch { $type = 'chore' }
    }

    $slug = ($text.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    if ($slug.Length -gt 40) {
        $slug = $slug.Substring(0, 40)
        $cut = $slug.LastIndexOf('-')
        if ($cut -gt 15) { $slug = $slug.Substring(0, $cut) }
        $slug = $slug.Trim('-')
    }
    if (-not $slug) { $slug = Get-Date -Format 'yyyyMMdd-HHmm' }
    return "$type/$slug"
}

function Resolve-AutomaticBranch {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Repository
    )
    if (-not $Options.AutoBranch -or $Options.Branch) { return }
    if ($Repository.CurrentBranch -and $Repository.CurrentBranch -ne $Repository.DefaultBranch) { return }

    $status = Invoke-GitCommand -Arguments @('status', '--porcelain=v1') -WorkingDirectory $Repository.Root
    if (@($status.Output).Count -eq 0) {
        throw (New-ToolException -Message "Nothing to ship: the working tree is clean on '$($Repository.DisplayBranch)'." -Hint 'Make a change first, or name an existing branch with --branch.')
    }
    if (-not $Options.Message) { return }

    $baseName = New-BranchNameFromMessage -Message $Options.Message
    $candidate = $baseName
    $suffix = 2
    while ((Test-GitRefExists -Ref "refs/heads/$candidate" -Root $Repository.Root) -or
        ($Repository.RemoteName -and (Test-GitRefExists -Ref "refs/remotes/$($Repository.RemoteName)/$candidate" -Root $Repository.Root))) {
        $candidate = "$baseName-$suffix"
        $suffix++
    }
    Write-LogInfo "On '$($Repository.DisplayBranch)', so the work goes to a new branch: $candidate"
    $Options.Branch = $candidate
}

# ---- module: 14-quick-actions.ps1 ----
# ----------------------------------------------------------------------------
# Quick actions (-Action <name> -Values ...), reached through the shortcut verbs
# ----------------------------------------------------------------------------
# Scope: none    = needs no repository and no token
#        local   = a working tree, no GitHub remote required, no token required
#        repo    = a working tree with a github.com remote
#        account = a token for the GitHub API, no working tree required
# NeedsApi: the action talks to api.github.com, so a token is mandatory (unless -DryRun).
# Quiet: print the output only, without the execution summary.
$QUICK_ACTIONS = [ordered]@{
    help       = @{ Handler = 'Invoke-QuickHelp';        Scope = 'none';    NeedsApi = $false; Quiet = $true }
    version    = @{ Handler = 'Invoke-QuickVersion';     Scope = 'none';    NeedsApi = $false; Quiet = $true }
    config     = @{ Handler = 'Invoke-QuickConfig';      Scope = 'none';    NeedsApi = $false; Quiet = $false }
    install    = @{ Handler = 'Invoke-QuickInstall';     Scope = 'none';    NeedsApi = $false; Quiet = $false }
    encrypt    = @{ Handler = 'Invoke-QuickEncrypt';     Scope = 'none';    NeedsApi = $false; Quiet = $false }
    accountbackup = @{ Handler = 'Invoke-QuickAccountBackup'; Scope = 'none'; NeedsApi = $false; Quiet = $false }
    ignore     = @{ Handler = 'Invoke-QuickIgnore';      Scope = 'none';    NeedsApi = $false; Quiet = $false }
    license    = @{ Handler = 'Invoke-QuickLicense';     Scope = 'none';    NeedsApi = $false; Quiet = $false }
    pin        = @{ Handler = 'Invoke-QuickPin';         Scope = 'local';   NeedsApi = $false; Quiet = $false }
    scan       = @{ Handler = 'Invoke-QuickScan';        Scope = 'local';   NeedsApi = $false; Quiet = $false }
    hooks      = @{ Handler = 'Invoke-QuickHooks';       Scope = 'local';   NeedsApi = $false; Quiet = $false }
    worktree   = @{ Handler = 'Invoke-QuickWorktree';    Scope = 'local';   NeedsApi = $false; Quiet = $false }
    conflicts  = @{ Handler = 'Invoke-QuickConflicts';   Scope = 'local';   NeedsApi = $false; Quiet = $false }
    branches   = @{ Handler = 'Invoke-QuickBranches';    Scope = 'local';   NeedsApi = $false; Quiet = $true }
    delbranch  = @{ Handler = 'Invoke-QuickDeleteBranch'; Scope = 'local';  NeedsApi = $false; Quiet = $false }
    cleanup    = @{ Handler = 'Invoke-QuickCleanup';     Scope = 'local';   NeedsApi = $false; Quiet = $false }
    undo       = @{ Handler = 'Invoke-QuickUndo';        Scope = 'local';   NeedsApi = $false; Quiet = $false }
    stash      = @{ Handler = 'Invoke-QuickStash';       Scope = 'local';   NeedsApi = $false; Quiet = $false }
    stashpop   = @{ Handler = 'Invoke-QuickStashPop';    Scope = 'local';   NeedsApi = $false; Quiet = $false }
    stashlist  = @{ Handler = 'Invoke-QuickStashList';   Scope = 'local';   NeedsApi = $false; Quiet = $true }
    revert     = @{ Handler = 'Invoke-QuickRevert';      Scope = 'repo';    NeedsApi = $false; Quiet = $false }
    pull       = @{ Handler = 'Invoke-QuickPull';        Scope = 'repo';    NeedsApi = $false; Quiet = $false }
    rebase     = @{ Handler = 'Invoke-QuickRebase';      Scope = 'repo';    NeedsApi = $false; Quiet = $false }
    merge      = @{ Handler = 'Invoke-QuickMerge';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    comment    = @{ Handler = 'Invoke-QuickComment';     Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    close      = @{ Handler = 'Invoke-QuickClose';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    reopen     = @{ Handler = 'Invoke-QuickReopen';      Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    label      = @{ Handler = 'Invoke-QuickLabel';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    reviewers  = @{ Handler = 'Invoke-QuickReviewers';   Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    issues     = @{ Handler = 'Invoke-QuickIssues';      Scope = 'repo';    NeedsApi = $true;  Quiet = $true }
    runs       = @{ Handler = 'Invoke-QuickRuns';        Scope = 'repo';    NeedsApi = $true;  Quiet = $true }
    rerun      = @{ Handler = 'Invoke-QuickRerun';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    pages      = @{ Handler = 'Invoke-QuickPages';       Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    visibility = @{ Handler = 'Invoke-QuickVisibility';  Scope = 'repo';    NeedsApi = $true;  Quiet = $false }
    init       = @{ Handler = 'Invoke-QuickInit';        Scope = 'account'; NeedsApi = $true;  Quiet = $false }
    clone      = @{ Handler = 'Invoke-QuickClone';       Scope = 'account'; NeedsApi = $false; Quiet = $false }
    fork       = @{ Handler = 'Invoke-QuickFork';        Scope = 'account'; NeedsApi = $true;  Quiet = $false }
    repos      = @{ Handler = 'Invoke-QuickRepos';       Scope = 'account'; NeedsApi = $true;  Quiet = $true }
    repodel    = @{ Handler = 'Invoke-QuickRepoDelete';  Scope = 'account'; NeedsApi = $true;  Quiet = $false }
    gist       = @{ Handler = 'Invoke-QuickGist';        Scope = 'account'; NeedsApi = $true;  Quiet = $false }
}

$GITIGNORE_TEMPLATES = [ordered]@{
    base    = @('.env', '.env.*', '!.env.example', '*.log', '.DS_Store', 'Thumbs.db')
    web     = @('node_modules/', 'dist/', 'build/', '.cache/', '*.local')
    node    = @('node_modules/', 'npm-debug.log*', 'yarn-error.log*', 'dist/', 'coverage/', '.next/', '.nuxt/', '.parcel-cache/')
    python  = @('__pycache__/', '*.py[cod]', '.venv/', 'venv/', '.pytest_cache/', '.mypy_cache/', '*.egg-info/', 'dist/', 'build/')
    dotnet  = @('bin/', 'obj/', '*.user', '.vs/', '*.suo', 'packages/')
    java    = @('*.class', 'target/', '.gradle/', 'build/', 'out/')
    windows = @('Thumbs.db', 'ehthumbs.db', 'Desktop.ini', '$RECYCLE.BIN/', '*.lnk')
    vscode  = @('.vscode/', '.idea/', '*.swp')
}

$LICENSE_TEMPLATES = @{
    mit       = @'
MIT License

Copyright (c) {year} {holder}

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
'@
    unlicense = @'
This is free and unencumbered software released into the public domain.

Anyone is free to copy, modify, publish, use, compile, sell, or
distribute this software, either in source code form or as a compiled
binary, for any purpose, commercial or non-commercial, and by any means.

In jurisdictions that recognize copyright laws, the author or authors
of this software dedicate any and all copyright interest in the
software to the public domain. We make this dedication for the benefit
of the public at large and to the detriment of our heirs and
successors. We intend this dedication to be an overt act of
relinquishment in perpetuity of all present and future rights to this
software under copyright law.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS BE LIABLE FOR ANY CLAIM, DAMAGES OR
OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE,
ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
OTHER DEALINGS IN THE SOFTWARE.

For more information, please refer to <https://unlicense.org>
'@
}

function Register-QuickAction {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Handler,
        [Parameter(Mandatory)][ValidateSet('none', 'local', 'repo', 'account')][string]$Scope,
        [bool]$NeedsApi = $false,
        [bool]$Quiet = $false
    )
    if ($QUICK_ACTIONS.Contains($Name)) { throw "gh-tool: duplicate quick action '$Name'." }
    $QUICK_ACTIONS[$Name] = @{ Handler = $Handler; Scope = $Scope; NeedsApi = $NeedsApi; Quiet = $Quiet }
}

function Test-QuickActionNeedsApi {
    param([Parameter(Mandatory)]$Options)
    if (-not $Options.Action) { return $false }
    $definition = $QUICK_ACTIONS[[string]$Options.Action]
    return [bool]($definition -and $definition.NeedsApi)
}

function Test-QuickActionIsLocal {
    param([Parameter(Mandatory)]$Options)
    if (-not $Options.Action) { return $false }
    $definition = $QUICK_ACTIONS[[string]$Options.Action]
    return [bool]($definition -and $definition.Scope -eq 'local')
}

function Get-QuickViolations {
    param([Parameter(Mandatory)]$Options)
    $violations = [System.Collections.Generic.List[string]]::new()
    if (-not $QUICK_ACTIONS.Contains([string]$Options.Action)) {
        $violations.Add("Unknown action '$($Options.Action)'. Known: $(@($QUICK_ACTIONS.Keys) -join ', ').")
    }
    if ($Options.Action -eq 'push' -and $Options.NoPush) {
        $violations.Add('push cannot be combined with --no-push.')
    }
    return $violations
}

function Get-WorkingRoot {
    $root = Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel')
    if ($root) { return $root }
    return (Get-Location).ProviderPath
}

function ConvertFrom-RepositoryReference {
    param(
        [Parameter(Mandatory)][string]$Text,
        [string]$DefaultOwner = ''
    )
    $clean = $Text.Trim()
    if ($clean -match '^(?:https?://github\.com/|git@github\.com:)(?<owner>[^/]+)/(?<name>[^/]+?)(?:\.git)?/?$') {
        return @{ Owner = $Matches['owner']; Name = $Matches['name'] }
    }
    if ($clean -match '^(?<owner>[A-Za-z0-9-]+)/(?<name>[A-Za-z0-9._-]+)$') {
        return @{ Owner = $Matches['owner']; Name = $Matches['name'] }
    }
    if ($DefaultOwner -and $clean -match '^[A-Za-z0-9._-]+$') {
        return @{ Owner = $DefaultOwner; Name = $clean }
    }
    throw (New-ToolException -Message "'$Text' is not a repository reference." -Hint 'Use owner/name, a github.com URL, or just a name for one of your own repositories.')
}

function Get-AuthenticatedLogin {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Account -and $Context.Token -and $Context.Token.Kind -eq 'account') {
        $storedLogin = [string](Get-OptionalProperty -InputObject $Context.Account -Name 'login')
        if ($storedLogin) { return $storedLogin }
    }
    if ($Context.Token -and -not $Context.Options.DryRun) {
        $user = Invoke-GitHubApi -Method 'Get' -Endpoint 'user' -Token $Context.Token.Value -Operation 'Reading the authenticated user'
        return [string]$user.login
    }
    return $null
}

function Resolve-QuickTargetNumber {
    param(
        [Parameter(Mandatory)]$Context,
        [int]$Number = 0
    )
    if ($Number -gt 0) { return $Number }
    if ($Context.Options.DryRun) { return 0 }
    $Context.Options.PrNumber = 0
    return (Resolve-PullRequestNumber -Context $Context)
}

function Format-TargetNumber {
    param([int]$Number)
    if ($Number -gt 0) { return "$Number" }
    return '<number>'
}

function New-QuickMinimalContext {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    return [pscustomobject]@{ Options = $Options; Report = $Report; Repository = $null; Token = $null; Account = $null; TargetBranch = $null }
}

# A token-and-git context for actions that talk to GitHub but need no repository (init, clone, gist, ...).
function New-AccountContext {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    Enter-Step -Report $Report -Name 'Validate environment'
    Initialize-ProcessSettings
    Confirm-GitIsInstalled

    $insideWorkTree = Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree')
    $root = if ($insideWorkTree -eq 'true') { Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel') } else { $null }
    $searchRoot = if ($root) { $root } else { (Get-Location).ProviderPath }

    $needsApi = Test-QuickActionNeedsApi -Options $Options
    $auth = Resolve-RunAuthentication -Repository ([pscustomobject]@{ Root = $searchRoot }) -RequestedAccount $Options.Account -IsDryRun ([bool]$Options.DryRun) -TokenRequired $needsApi
    $token = if ($auth) { [pscustomobject]@{ Value = $auth.Value; Source = $auth.Source; Kind = $auth.Kind } } else { $null }

    if ($token -and $token.Kind -eq 'account') {
        $script:PreviousGhToken = $env:GH_TOKEN
        $script:GhTokenTouched = $true
        $env:GH_TOKEN = $token.Value
    }

    $context = [pscustomobject]@{
        Options      = $Options
        Repository   = [pscustomobject]@{ Root = $root; RemoteName = $DEFAULT_REMOTE_NAME; DefaultBranch = $FALLBACK_DEFAULT_BRANCH; Owner = $null; Name = $null }
        Token        = $token
        Account      = if ($auth) { $auth.Account } else { $null }
        Report       = $Report
        TargetBranch = $null
    }
    if ($needsApi -and $token -and -not $Options.DryRun) { Confirm-TokenIsAccepted -Context $context }

    $tokenSource = if ($token) { $token.Source } else { 'no token' }
    Write-StepResult -Report $Report -Name 'Validate environment' -Outcome 'Success' -Detail "as $tokenSource"
    return $context
}

function Invoke-QuickWorkflow {
    param(
        [Parameter(Mandatory)]$Options,
        [Parameter(Mandatory)]$Report
    )
    $action = [string]$Options.Action
    $definition = $QUICK_ACTIONS[$action]
    if (-not $definition) {
        throw (New-ToolException -Message "Unknown action '$action'." -Hint "Known: $(@($QUICK_ACTIONS.Keys) -join ', ')")
    }

    $context = switch ($definition.Scope) {
        'none' { New-QuickMinimalContext -Options $Options -Report $Report }
        'account' { New-AccountContext -Options $Options -Report $Report }
        default { New-ToolContext -Options $Options -Report $Report }
    }
    if ($definition.Quiet) { $Report.Quiet = $true }
    if ($action -in $JOURNALED_ACTIONS -and (Get-OptionalProperty -InputObject $context -Name 'Repository')) { Save-ActionSnapshot -Context $context -Action $action }
    & $definition.Handler -Context $context
}

# --- tool actions ------------------------------------------------------------
function Invoke-QuickHelp {
    param([Parameter(Mandatory)]$Context)
    $topic = @($Context.Options.Values) | Select-Object -First 1
    Show-QuickHelp -Verb ([string]$topic)
}

function Invoke-QuickVersion {
    param([Parameter(Mandatory)]$Context)
    Write-Host ''
    Write-TreeLine -Text "Version      $TOOL_VERSION" -IsLast $false
    Write-TreeLine -Text "Script       $script:ToolEntryPath" -IsLast $false
    Write-TreeLine -Text "Accounts     $(Get-AccountsFilePath)" -IsLast $false
    Write-TreeLine -Text "Settings     $(Get-ToolStatePath)" -IsLast $false
    Write-TreeLine -Text "PowerShell   $($PSVersionTable.PSVersion)" -IsLast $false
    Write-TreeLine -Text ('Git          ' + [string](Get-GitOutputOrNull -Arguments @('--version'))) -IsLast $true
}

function Invoke-QuickConfig {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Settings'
    $options = $Context.Options
    $values = @($options.Values)
    $state = Read-ToolState

    if ($values.Count -eq 0) {
        Write-Host ''
        foreach ($key in $TOOL_SETTING_DEFAULTS.Keys) {
            $isCustom = $state.settings.ContainsKey($key)
            $current = if ($isCustom) { [string]$state.settings[$key] } else { [string]$TOOL_SETTING_DEFAULTS[$key] }
            $note = if ($isCustom) { '' } else { '  (default)' }
            Write-Host ('  {0,-20}{1}{2}' -f $key, $current, $note)
        }
        Write-Host ''
        Write-Host '  Change one with: cfg <key> <value>     Reset with: cfg <key> default' -ForegroundColor DarkGray
        $Context.Report.Quiet = $true
        return
    }

    Enter-Step -Report $Context.Report -Name $stepName
    $key = [string]$values[0]
    $matchedKey = @($TOOL_SETTING_DEFAULTS.Keys | Where-Object { $_ -eq $key }) | Select-Object -First 1
    if (-not $matchedKey) {
        throw (New-ToolException -Message "Unknown setting '$key'." -Hint "Known settings: $(@($TOOL_SETTING_DEFAULTS.Keys) -join ', ')")
    }
    if ($values.Count -eq 1) {
        $current = if ($state.settings.ContainsKey($matchedKey)) { $state.settings[$matchedKey] } else { $TOOL_SETTING_DEFAULTS[$matchedKey] }
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "$matchedKey = $current"
        return
    }

    $newValue = (@($values | Select-Object -Skip 1) -join ',').Trim()
    if ($newValue -eq 'default') {
        $null = $state.settings.Remove($matchedKey)
        $newValue = [string]$TOOL_SETTING_DEFAULTS[$matchedKey]
    }
    else {
        if ($matchedKey -eq 'mergeMethod' -and $newValue -notin @('merge', 'squash', 'rebase')) {
            throw (New-ToolException -Message "'$newValue' is not a merge method." -Hint 'Use merge, squash, or rebase.')
        }
        $state.settings[$matchedKey] = $newValue
    }
    if (-not $options.DryRun) { Save-ToolState -State $state }
    Complete-Step -Context $Context -Name $stepName -Detail "$matchedKey = $newValue"
}

function Get-LauncherCompleterScript {
    param([Parameter(Mandatory)][string]$AccountsFilePath)
    $verbList = (($SHORTCUTS | ForEach-Object { "'$($_.Verb)'" }) -join ', ')
    $flagList = ((($GNU_OPTION_TABLE.Keys | Sort-Object) | ForEach-Object { "'$_'" }) -join ', ')
    $accountsLiteral = ConvertTo-SingleQuotedLiteral -Text $AccountsFilePath
    return @"
Register-ArgumentCompleter -CommandName g -ScriptBlock {
    param(`$wordToComplete, `$commandAst, `$cursorPosition)
    `$verbs = @($verbList)
    `$flags = @($flagList)
    `$subcommands = @{
        'run' = @('list', 'view', 'logs', 'watch', 'dispatch', 'cancel', 'rerun')
        'checks' = @('pr', 'commit')
        'release' = @('list', 'view', 'create', 'delete')
        'labels' = @('list', 'create', 'edit', 'delete')
        'milestones' = @('list', 'view', 'create', 'edit', 'delete')
        'projects' = @('list', 'view', 'add', 'remove')
        'secrets' = @('list', 'set', 'delete')
        'vars' = @('list', 'view', 'set', 'delete')
        'search' = @('repos', 'code', 'issues', 'prs')
        'oops' = @('list')
        'bump' = @('major', 'minor', 'patch')
        'pick' = @('branches', 'stashes')
        'worktree' = @('add', 'remove', 'prune', 'list')
        'ins' = @('remove', 'show')
    }
    `$branchVerbs = @('br', 'ck', 'bd', 'rb', 'run', 'checks')
    `$prVerbs = @('pv', 'wt', 'ub', 'bs', 'mg', 'co', 'cx', 'ro', 'lb', 'rr', 'checks')
    `$repoVerbs = @('cn', 'fk', 'rd', 'vs')
    `$elements = @(`$commandAst.CommandElements | ForEach-Object { `$_.ToString() })
    `$completeVerb = (`$elements.Count -le 1) -or (`$elements.Count -eq 2 -and `$wordToComplete)
    `$candidates = @()
    if (`$completeVerb) { `$candidates = `$verbs }
    elseif (`$wordToComplete -like '--*') { `$candidates = `$flags }
    elseif (`$subcommands.ContainsKey(`$elements[1]) -and `$elements.Count -le 3) { `$candidates = @(`$subcommands[`$elements[1]]) }
    elseif (`$branchVerbs -contains `$elements[1]) {
        `$candidates = @(& git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>`$null) + @(& git tag --list 2>`$null)
    }
    elseif (`$prVerbs -contains `$elements[1] -and (Get-Command gh -ErrorAction SilentlyContinue)) {
        `$candidates = @(& gh pr list --state all --limit 30 --json number --jq '.[].number' 2>`$null)
    }
    elseif (`$repoVerbs -contains `$elements[1] -and (Get-Command gh -ErrorAction SilentlyContinue)) {
        `$candidates = @(& gh repo list --limit 50 --json nameWithOwner --jq '.[].nameWithOwner' 2>`$null)
    }
    elseif (@('au', 'at', 'ar', 'an') -contains `$elements[1] -and (Test-Path -LiteralPath $accountsLiteral)) {
        `$candidates = @((Get-Content -LiteralPath $accountsLiteral -Raw | ConvertFrom-Json).accounts | ForEach-Object { `$_.id })
    }
    `$candidates | Where-Object { `$_ -like "`$wordToComplete*" } | ForEach-Object {
        [System.Management.Automation.CompletionResult]::new(`$_, `$_, 'ParameterValue', `$_)
    }
}
"@
}

function Get-LauncherBlock {
    $scriptLiteral = ConvertTo-SingleQuotedLiteral -Text $script:ToolEntryPath
    $completer = Get-LauncherCompleterScript -AccountsFilePath (Get-AccountsFilePath)
    return (@(
            $PROFILE_BLOCK_START
            "function g { & $scriptLiteral @args }"
            $completer.TrimEnd()
            $PROFILE_BLOCK_END
        ) -join "`n")
}

function Remove-LauncherBlock {
    param([AllowEmptyString()][string]$ProfileText = '')
    $pattern = '(?s)\r?\n?' + [regex]::Escape($PROFILE_BLOCK_START) + '.*?' + [regex]::Escape($PROFILE_BLOCK_END) + '\r?\n?'
    return ([regex]::Replace($ProfileText, $pattern, "`n")).TrimEnd()
}

function Invoke-QuickInstall {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Launcher'
    $options = $Context.Options
    $mode = [string](@($options.Values) | Select-Object -First 1)
    $block = Get-LauncherBlock

    if ($mode -eq 'show') {
        Write-Host ''
        Write-Host $block
        $Context.Report.Quiet = $true
        return
    }

    $profilePath = if ($PROFILE) { [string]$PROFILE.CurrentUserAllHosts } else { '' }
    if (-not $profilePath) {
        throw (New-ToolException -Message 'This PowerShell host has no profile path.' -Hint 'Run ins show and paste the block into your profile by hand.')
    }

    Enter-Step -Report $Context.Report -Name $stepName
    $existing = if (Test-Path -LiteralPath $profilePath -PathType Leaf) { [System.IO.File]::ReadAllText($profilePath) } else { '' }
    $cleaned = Remove-LauncherBlock -ProfileText $existing

    if ($mode -eq 'remove') {
        if ($options.DryRun) { Write-LogDryRun "remove the launcher block from $profilePath"; Complete-Step -Context $Context -Name $stepName -Detail 'would remove g'; return }
        if ($cleaned -eq $existing.TrimEnd()) {
            Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'no launcher block found'
            return
        }
        [System.IO.File]::WriteAllText($profilePath, $cleaned + "`n", [System.Text.UTF8Encoding]::new($true))
        Complete-Step -Context $Context -Name $stepName -Detail "removed g from $profilePath"
        return
    }

    $newText = if ($cleaned) { $cleaned + "`n`n" + $block + "`n" } else { $block + "`n" }
    if ($options.DryRun) {
        Write-LogDryRun "write the launcher block to $profilePath"
        Complete-Step -Context $Context -Name $stepName -Detail 'would install g'
        return
    }
    $profileDirectory = Split-Path -Parent $profilePath
    if ($profileDirectory -and -not (Test-Path -LiteralPath $profileDirectory)) { $null = New-Item -ItemType Directory -Path $profileDirectory -Force }
    [System.IO.File]::WriteAllText($profilePath, $newText, [System.Text.UTF8Encoding]::new($true))
    Complete-Step -Context $Context -Name $stepName -Detail "g installed in $profilePath"
    Write-LogInfo 'Open a new PowerShell window (or run: . $PROFILE.CurrentUserAllHosts) and type: g h'
    if ($PSVersionTable.PSVersion.Major -ge 6 -and (Test-IsWindowsPlatform)) {
        Write-LogInfo 'Windows PowerShell 5.1 has its own profile: run this once there too if you use both.'
    }
}

function Invoke-QuickEncrypt {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Encrypt tokens'
    Enter-Step -Report $Context.Report -Name $stepName
    if (-not (Test-IsWindowsPlatform)) {
        throw (New-ToolException -Message 'Token encryption uses Windows DPAPI and is only available on Windows.' -Hint 'On this platform keep gh-accounts.json private (chmod 600).')
    }
    $config = Get-AccountsConfig
    if (-not $config) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "no $ACCOUNTS_FILE_NAME yet"
        return
    }
    $plain = @($config.Accounts | Where-Object { $_.token }).Count
    if ($Context.Options.DryRun) {
        Write-LogDryRun "encrypt $plain stored PAT(s) in $($config.Path)"
        Complete-Step -Context $Context -Name $stepName -Detail "$plain PAT(s) would be encrypted"
        return
    }
    $null = Save-AccountsConfig -Config $config
    Complete-Step -Context $Context -Name $stepName -Detail "$plain PAT(s) now encrypted for this Windows user"
}

function Get-IgnoreRulesForTemplates {
    param([Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Names)
    $selected = [System.Collections.Generic.List[string]]::new()
    foreach ($name in $Names) {
        $key = $name.ToLowerInvariant()
        if (-not $GITIGNORE_TEMPLATES.Contains($key)) {
            throw (New-ToolException -Message "No .gitignore template named '$name'." -Hint "Templates: $(@($GITIGNORE_TEMPLATES.Keys) -join ', ')")
        }
        if (-not $selected.Contains($key)) { $selected.Add($key) }
    }
    return @($selected)
}

function Add-GitIgnoreRules {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string[]]$TemplateNames
    )
    $path = Join-Path $Root '.gitignore'
    $existingText = if (Test-Path -LiteralPath $path -PathType Leaf) { [System.IO.File]::ReadAllText($path) } else { '' }
    $present = [System.Collections.Generic.HashSet[string]]::new([string[]]@($existingText -split "`r?`n" | ForEach-Object { $_.Trim() }))

    $additions = [System.Collections.Generic.List[string]]::new()
    $addedCount = 0
    foreach ($name in $TemplateNames) {
        $missing = @($GITIGNORE_TEMPLATES[$name] | Where-Object { -not $present.Contains($_) })
        if ($missing.Count -eq 0) { continue }
        if ($additions.Count -gt 0 -or $existingText.TrimEnd()) { $additions.Add('') }
        $additions.Add("# $name")
        foreach ($rule in $missing) { $additions.Add($rule); [void]$present.Add($rule); $addedCount++ }
    }
    if ($addedCount -eq 0) { return 0 }

    $prefix = if ($existingText -and -not $existingText.EndsWith("`n")) { "`n" } else { '' }
    [System.IO.File]::WriteAllText($path, $existingText + $prefix + ($additions -join "`n") + "`n", [System.Text.UTF8Encoding]::new($false))
    return $addedCount
}

function Invoke-QuickIgnore {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Update .gitignore'
    Enter-Step -Report $Context.Report -Name $stepName

    $requested = @($Context.Options.Values)
    if ($requested.Count -eq 0) {
        throw (New-ToolException -Message 'ig needs at least one template.' -Hint "Templates: $(@($GITIGNORE_TEMPLATES.Keys) -join ', ')")
    }
    $names = Get-IgnoreRulesForTemplates -Names $requested
    $root = Get-WorkingRoot
    if ($Context.Options.DryRun) {
        Write-LogDryRun "add the $($names -join ', ') rules to $(Join-Path $root '.gitignore')"
        Complete-Step -Context $Context -Name $stepName -Detail "templates: $($names -join ', ')"
        return
    }
    $added = Add-GitIgnoreRules -Root $root -TemplateNames $names
    $detail = if ($added -gt 0) { "$added rule(s) added for $($names -join ', ')" } else { 'already up to date' }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
    if ($added -gt 0) { Write-LogInfo 'Files that are already tracked stay tracked; untrack one with: git rm --cached <file>' }
}

function Invoke-QuickLicense {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Write LICENSE'
    Enter-Step -Report $Context.Report -Name $stepName

    $kind = (Get-FirstValueLowercase -Values $Context.Options.Values)
    if (-not $kind) { $kind = 'mit' }
    if (-not $LICENSE_TEMPLATES.ContainsKey($kind)) {
        throw (New-ToolException -Message "No license template named '$kind'." -Hint "Available: $(@($LICENSE_TEMPLATES.Keys | Sort-Object) -join ', ')")
    }
    $root = Get-WorkingRoot
    $path = Join-Path $root 'LICENSE'
    if ((Test-Path -LiteralPath $path) -and -not $Context.Options.Yes) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'LICENSE already exists (use --yes to replace it)'
        return
    }
    $holder = Get-GitOutputOrNull -Arguments @('config', '--get', 'user.name')
    if (-not $holder) { $holder = [Environment]::UserName }
    $text = $LICENSE_TEMPLATES[$kind].Replace('{year}', [string](Get-Date).Year).Replace('{holder}', $holder)

    if ($Context.Options.DryRun) {
        Write-LogDryRun "write the $kind license for $holder to $path"
        Complete-Step -Context $Context -Name $stepName -Detail $kind
        return
    }
    [System.IO.File]::WriteAllText($path, $text.TrimEnd() + "`n", [System.Text.UTF8Encoding]::new($false))
    Complete-Step -Context $Context -Name $stepName -Detail "$kind license for $holder"
}

function Invoke-QuickPin {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pin account'
    $options = $Context.Options
    $key = Get-RepositoryKey -Repository $Context.Repository
    if (-not $key) { throw (New-ToolException -Message 'This repository cannot be identified.' -Hint 'Run it inside a Git working tree.') }

    $state = Read-ToolState
    $requested = [string](@($options.Values) | Select-Object -First 1)
    if (-not $requested) {
        $current = if ($state.pins.ContainsKey($key)) { [string]$state.pins[$key] } else { 'none' }
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "$key is pinned to: $current"
        return
    }

    Enter-Step -Report $Context.Report -Name $stepName
    if (Test-IsClearAccountValue -Value $requested) {
        $null = $state.pins.Remove($key)
        if (-not $options.DryRun) { Save-ToolState -State $state }
        Complete-Step -Context $Context -Name $stepName -Detail "$key is no longer pinned"
        return
    }

    $config = Get-AccountsConfig
    if (-not $config) { throw (New-ToolException -Message "There is no $ACCOUNTS_FILE_NAME yet." -Hint 'Run ac to create it.') }
    $entry = Get-AccountEntry -Config $config -Id $requested
    $state.pins[$key] = $entry.id
    if (-not $options.DryRun) { Save-ToolState -State $state }
    Complete-Step -Context $Context -Name $stepName -Detail "$key now uses account '$($entry.id)'"
}

# ---- module: 15-quick-handlers.ps1 ----
function Invoke-HistorySecretScan {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$StepName)
    $values = @($Context.Options.Values)
    $count = 300
    if ($values.Count -gt 1 -and (Test-IsPositiveInteger $values[1])) { $count = [int]$values[1] }

    $format = '--pretty=format:@@commit %h'
    $log = Invoke-GitCommand -Arguments @('log', '--all', "-n$count", '-p', '-U0', '--no-color', '--no-ext-diff', $format) -WorkingDirectory $Context.Repository.Root
    if ($log.ExitCode -ne 0) {
        Write-StepResult -Report $Context.Report -Name $StepName -Outcome 'Skipped' -Detail 'the repository has no commits yet'
        return
    }

    $findings = [System.Collections.Generic.List[string]]::new()
    $currentCommit = ''
    $chunk = [System.Collections.Generic.List[string]]::new()
    $flush = {
        foreach ($hit in (Find-SecretsInDiff -DiffLines @($chunk))) {
            $findings.Add("$currentCommit  $($hit.File):$($hit.Line)  $($hit.Rule) $($hit.Snippet)".TrimEnd())
        }
        $chunk.Clear()
    }
    foreach ($line in @($log.Output)) {
        if ($line.StartsWith('@@commit ')) {
            & $flush
            $currentCommit = $line.Substring(9)
            continue
        }
        $chunk.Add([string]$line)
    }
    & $flush

    if ($findings.Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $StepName -Outcome 'Success' -Detail "no secrets in the last $count commits of every branch"
        return
    }
    throw (New-ToolException -Message "$($findings.Count) possible secret(s) in the history." -Hint 'Rotate any real token first. Removing it from history needs git filter-repo and a force-push.' -Details @($findings | Select-Object -First 12))
}

function Invoke-QuickScan {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Scan for secrets'
    Enter-Step -Report $Context.Report -Name $stepName

    if ([string](@($Context.Options.Values) | Select-Object -First 1) -eq 'history') {
        Invoke-HistorySecretScan -Context $Context -StepName $stepName
        return
    }

    $staged = @((Invoke-GitCommand -Arguments @('diff', '--cached', '--name-only') -WorkingDirectory $Context.Repository.Root).Output)
    $mode = if ($staged.Count -gt 0) { 'staged' } else { 'worktree' }
    $findings = @(Get-SecretFindings -Context $Context -Mode $mode)
    $scope = if ($mode -eq 'staged') { 'staged changes' } else { 'working tree changes' }

    if ($findings.Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail "no secrets found in $scope"
        return
    }
    $details = @($findings | Select-Object -First 12 | ForEach-Object {
            $where = if ($_.Line -gt 0) { "$($_.File):$($_.Line)" } else { $_.File }
            "$where  $($_.Rule) $($_.Snippet)".TrimEnd()
        })
    throw (New-ToolException -Message "$($findings.Count) possible secret(s) in $scope." -Hint 'Remove them before committing, and rotate any real token that was exposed.' -Details $details)
}

# --- history and branches ----------------------------------------------------
function Resolve-ConflictedFiles {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Operation,
        [Parameter(Mandatory)][ValidateSet('mine', 'theirs')][string]$Side,
        [Parameter(Mandatory)][string]$StepName
    )
    $root = $Context.Repository.Root
    $conflicted = @((Invoke-GitCommand -Arguments @('diff', '--name-only', '--diff-filter=U') -WorkingDirectory $root).Output | Where-Object { $_ })
    $named = @($Context.Options.Values | Select-Object -Skip 1)
    $files = @(if ($named.Count -gt 0) { $conflicted | Where-Object { $_ -in $named } } else { $conflicted })
    if ($files.Count -eq 0) { throw (New-ToolException -Message 'No matching conflicted files.' -Hint 'Run cf to list them.') }

    # During a rebase git swaps the sides: "ours" is the branch being rebased onto, "theirs" is your work.
    $isMine = $Side -eq 'mine'
    $gitSide = if ($Operation -eq 'rebase') { if ($isMine) { '--theirs' } else { '--ours' } } else { if ($isMine) { '--ours' } else { '--theirs' } }
    Confirm-DestructiveAction -Options $Context.Options -Description "Keeping $Side for $($files.Count) file(s) discards the other side's changes in them."
    Invoke-GitMutation -Context $Context -Arguments (@('checkout', $gitSide, '--') + $files) -Operation "Keeping $Side" | Out-Null
    Invoke-GitMutation -Context $Context -Arguments (@('add', '--') + $files) -Operation 'Marking resolved' | Out-Null
    Complete-Step -Context $Context -Name $StepName -Detail "kept $Side for $($files.Count) file(s); continue with: git $Operation --continue"
}

function Invoke-QuickConflicts {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Conflicts'
    $root = $Context.Repository.Root
    Enter-Step -Report $Context.Report -Name $stepName

    $gitDirectory = Get-GitOutputOrNull -Arguments @('rev-parse', '--absolute-git-dir') -WorkingDirectory $root
    $operation = $null
    $abortArguments = $null
    if (Test-Path -LiteralPath (Join-Path $gitDirectory 'rebase-merge')) { $operation = 'rebase'; $abortArguments = @('rebase', '--abort') }
    elseif (Test-Path -LiteralPath (Join-Path $gitDirectory 'rebase-apply')) { $operation = 'rebase'; $abortArguments = @('rebase', '--abort') }
    elseif (Test-Path -LiteralPath (Join-Path $gitDirectory 'MERGE_HEAD')) { $operation = 'merge'; $abortArguments = @('merge', '--abort') }
    elseif (Test-Path -LiteralPath (Join-Path $gitDirectory 'CHERRY_PICK_HEAD')) { $operation = 'cherry-pick'; $abortArguments = @('cherry-pick', '--abort') }
    elseif (Test-Path -LiteralPath (Join-Path $gitDirectory 'REVERT_HEAD')) { $operation = 'revert'; $abortArguments = @('revert', '--abort') }

    if (-not $operation) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail 'no merge, rebase, cherry-pick, or revert in progress'
        return
    }

    $resolution = [string](@($Context.Options.Values) | Select-Object -First 1)
    if ($resolution -in @('mine', 'theirs')) {
        Resolve-ConflictedFiles -Context $Context -Operation $operation -Side $resolution -StepName $stepName
        return
    }

    $wantsAbort = [string](@($Context.Options.Values) | Select-Object -First 1) -eq 'abort'
    if ($wantsAbort) {
        Invoke-GitMutation -Context $Context -Arguments $abortArguments -Operation "Aborting the $operation" | Out-Null
        Complete-Step -Context $Context -Name $stepName -Detail "$operation aborted"
        return
    }

    $files = @((Invoke-GitCommand -Arguments @('diff', '--name-only', '--diff-filter=U') -WorkingDirectory $root).Output)
    Write-Host ''
    Write-LogWarning "A $operation is in progress with $($files.Count) conflicted file(s):"
    foreach ($file in $files) { Write-Host "  $file" -ForegroundColor Yellow }
    Write-Host ''
    Write-Host "  Fix the files, then: git add <files> ; git $operation --continue" -ForegroundColor DarkGray
    Write-Host '  Or back out with:   cf abort' -ForegroundColor DarkGray
    Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "$operation paused on $($files.Count) conflicted file(s)"
}

function Invoke-QuickBranches {
    param([Parameter(Mandatory)]$Context)
    $format = '%(HEAD)|%(refname:short)|%(committerdate:relative)|%(upstream:short)|%(upstream:track)|%(subject)'
    $result = Invoke-GitCommand -Arguments @('for-each-ref', '--sort=-committerdate', "--format=$format", 'refs/heads') -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Listing branches'

    Write-Host ''
    foreach ($line in @($result.Output)) {
        $fields = $line -split '\|', 6
        $isCurrent = $fields[0].Trim() -eq '*'
        $upstream = if ($fields[3]) { "$($fields[3]) $($fields[4])".Trim() } else { 'local only' }
        $color = if ($isCurrent) { 'Green' } else { 'Gray' }
        $marker = if ($isCurrent) { '*' } else { ' ' }
        Write-Host ('  {0} {1,-30} {2,-16} {3}' -f $marker, $fields[1], $fields[2], $upstream) -ForegroundColor $color
    }
    Write-Host ''
}

function Invoke-QuickDeleteBranch {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Delete branch'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $name = Get-RequiredWord -Words @($options.Values) -Index 0 -Usage 'bd <branch>'
    if ((Get-ProtectedBranchNames -Repository $repository) -contains $name) {
        throw (New-ToolException -Message "'$name' is a protected branch." -Hint 'Protected names come from: cfg protectedBranches')
    }
    if ($name -eq $repository.CurrentBranch) {
        throw (New-ToolException -Message "'$name' is checked out." -Hint 'Switch away first: br - (or br main)')
    }
    $existsLocally = Test-GitRefExists -Ref "refs/heads/$name" -Root $repository.Root
    $existsRemotely = [bool]$repository.RemoteName -and (Test-GitRefExists -Ref "refs/remotes/$($repository.RemoteName)/$name" -Root $repository.Root)
    if (-not $existsLocally -and -not $existsRemotely) {
        throw (New-ToolException -Message "No branch named '$name' locally or on the remote." -Hint 'List branches with: bl')
    }

    $where = @(if ($existsLocally) { 'locally' }; if ($existsRemotely) { "on $($repository.RemoteName)" }) -join ' and '
    Confirm-DestructiveAction -Options $options -Description "Delete branch '$name' ${where}?"

    if ($existsLocally) {
        $flag = if ($options.Yes) { '-D' } else { '-d' }
        if ($options.DryRun) { Write-LogDryRun "git branch $flag $name" }
        else {
            $result = Invoke-GitCommand -Arguments @('branch', $flag, $name) -WorkingDirectory $repository.Root
            if ($result.ExitCode -ne 0) {
                throw (New-ToolException -Message "'$name' has commits that are not merged." -Hint 'Add --yes to delete it anyway.' -Details @($result.Output | Select-Object -Last 3))
            }
        }
    }
    if ($existsRemotely) {
        Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('push', $repository.RemoteName, '--delete', $name)) -Operation "Deleting '$name' on the remote" | Out-Null
    }
    Complete-Step -Context $Context -Name $stepName -Detail "$name deleted $where"
}

function Invoke-QuickCleanup {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Clean branches'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    if ($repository.RemoteName) {
        Invoke-GitNetworkMutation -Context $Context -Arguments @('fetch', $repository.RemoteName, '--prune') -Operation 'Fetching and pruning the remote' | Out-Null
    }

    $protected = @(Get-ProtectedBranchNames -Repository $repository)
    if ($repository.CurrentBranch) { $protected += $repository.CurrentBranch }

    $listed = Invoke-GitCommand -Arguments @('for-each-ref', '--format=%(refname:short)|%(upstream:track)', 'refs/heads') -WorkingDirectory $repository.Root
    Confirm-GitSucceeded -Result $listed -Operation 'Listing branches'
    $goneBranches = @($listed.Output | Where-Object { $_ -match '\|\[gone\]' } | ForEach-Object { ($_ -split '\|')[0] })

    $baseRef = if ($repository.RemoteName -and (Test-GitRefExists -Ref "refs/remotes/$($repository.RemoteName)/$($repository.DefaultBranch)" -Root $repository.Root)) {
        "$($repository.RemoteName)/$($repository.DefaultBranch)"
    }
    else { $repository.DefaultBranch }
    $mergedResult = Invoke-GitCommand -Arguments @('branch', '--format=%(refname:short)', '--merged', $baseRef) -WorkingDirectory $repository.Root
    $mergedBranches = if ($mergedResult.ExitCode -eq 0) { @($mergedResult.Output) } else { @() }

    $candidates = @(@($goneBranches) + @($mergedBranches) | Where-Object { $_ -and $protected -notcontains $_ } | Select-Object -Unique)
    if ($candidates.Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Success' -Detail 'nothing to clean'
        return
    }

    $deleted = 0
    $kept = [System.Collections.Generic.List[string]]::new()
    foreach ($branch in $candidates) {
        if ($options.DryRun) { Write-LogDryRun "git branch -d $branch"; $deleted++; continue }
        $result = Invoke-GitCommand -Arguments @('branch', '-d', $branch) -WorkingDirectory $repository.Root
        if ($result.ExitCode -eq 0) { $deleted++; Write-LogInfo "deleted $branch"; continue }
        if ($goneBranches -contains $branch -and $options.Yes) {
            $forced = Invoke-GitCommand -Arguments @('branch', '-D', $branch) -WorkingDirectory $repository.Root
            if ($forced.ExitCode -eq 0) { $deleted++; Write-LogInfo "force-deleted $branch (its remote branch is gone)"; continue }
        }
        $kept.Add($branch)
    }
    if ($kept.Count -gt 0) {
        Write-LogWarning "Kept (not merged into $baseRef, e.g. squash-merged): $($kept -join ', ')  - add --yes to force-delete the ones whose remote is gone."
    }
    Complete-Step -Context $Context -Name $stepName -Detail "$deleted branch(es) removed, $($kept.Count) kept"
}

function Invoke-QuickUndo {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Undo commit'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $steps = if ($parsed.Number -gt 0) { $parsed.Number } else { 1 }
    $total = [int](Get-GitOutputOrNull -Arguments @('rev-list', '--count', 'HEAD') -WorkingDirectory $repository.Root)
    if ($total -le $steps) {
        throw (New-ToolException -Message "Cannot undo $steps commit(s): the history only has $total." -Hint 'The first commit cannot be undone this way.')
    }

    $subjects = @((Invoke-GitCommand -Arguments @('log', "-$steps", '--pretty=format:%h %s') -WorkingDirectory $repository.Root).Output)
    $upstream = Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', '@{u}') -WorkingDirectory $repository.Root
    $wasPushed = $false
    if ($upstream) {
        $check = Invoke-GitCommand -Arguments @('merge-base', '--is-ancestor', 'HEAD', $upstream) -WorkingDirectory $repository.Root
        $wasPushed = $check.ExitCode -eq 0
    }

    Invoke-GitMutation -Context $Context -Arguments @('reset', '--soft', "HEAD~$steps") -Operation 'Undoing the commit' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$steps commit(s) undone, changes are staged: $($subjects -join ' | ')"
    if ($wasPushed) {
        Write-LogWarning "That commit was already pushed to $upstream. Pushing the rewritten branch needs: am  (or --force)."
    }
}

function Invoke-QuickPush {
    param([Parameter(Mandatory)]$Context)
    $branch = [string]$Context.TargetBranch
    if (-not $branch) {
        throw (New-ToolException -Message 'Cannot push from a detached HEAD.' -Hint 'Check out a branch first (br <name> or ck <branch>), then run push again.')
    }
    Invoke-BranchPush -Context $Context
}

function Invoke-QuickRevert {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Revert commit'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $commit = Get-RequiredWord -Words @($options.Values) -Index 0 -Usage 'rv <commit>'
    $resolved = Get-GitOutputOrNull -Arguments @('rev-parse', '--verify', '--quiet', "$commit^{commit}") -WorkingDirectory $Context.Repository.Root
    if (-not $resolved -and -not $options.DryRun) {
        throw (New-ToolException -Message "'$commit' is not a commit." -Hint 'See recent commits with: lo')
    }
    $arguments = @(Get-GitIdentityArguments -Context $Context) + @('revert', '--no-edit', $commit)
    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Reverting $commit" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $commit

    if (-not $options.NoPush -and $Context.TargetBranch) { Invoke-BranchPush -Context $Context }
}

function Invoke-QuickStash {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Stash changes'
    Enter-Step -Report $Context.Report -Name $stepName

    $text = Join-ShortcutWords -Words @($Context.Options.Values)
    $label = if ($text) { $text } else { 'gh-tool ' + (Get-Date -Format 'yyyy-MM-dd HH:mm') }
    if (-not $Context.Options.DryRun -and @((Invoke-GitCommand -Arguments @('status', '--porcelain=v1') -WorkingDirectory $Context.Repository.Root).Output).Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'nothing to stash'
        return
    }
    Invoke-GitMutation -Context $Context -Arguments @('stash', 'push', '--include-untracked', '-m', $label) -Operation 'Stashing' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail $label
}

function Invoke-QuickStashPop {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pop stash'
    Enter-Step -Report $Context.Report -Name $stepName
    if (-not $Context.Options.DryRun -and -not (Get-GitOutputOrNull -Arguments @('stash', 'list') -WorkingDirectory $Context.Repository.Root)) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'there are no stashes'
        return
    }
    Invoke-GitMutation -Context $Context -Arguments @('stash', 'pop') -Operation 'Popping the stash' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail 'latest stash applied and dropped'
}

function Invoke-QuickStashList {
    param([Parameter(Mandatory)]$Context)
    $result = Invoke-GitCommand -Arguments @('stash', 'list') -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Listing stashes'
    Write-Host ''
    Write-GitOutput -Lines $result.Output -EmptyMessage 'No stashes.'
}

function Invoke-QuickPull {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pull'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $upstream = Get-GitOutputOrNull -Arguments @('rev-parse', '--abbrev-ref', '@{u}') -WorkingDirectory $repository.Root
    if (-not $upstream) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "'$($repository.DisplayBranch)' has no upstream yet (push it first)"
        return
    }
    Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('pull', '--rebase', '--autostash')) -Operation "Pulling $upstream" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.DisplayBranch) rebased on $upstream"
}

function Invoke-QuickRebase {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Rebase'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $baseName = [string](@($options.Values) | Select-Object -First 1)
    if (-not $baseName) { $baseName = $repository.DefaultBranch }
    if ($baseName -eq $repository.CurrentBranch) {
        throw (New-ToolException -Message "You are already on '$baseName'." -Hint 'Switch to the branch you want to rebase first.')
    }

    Invoke-GitNetworkMutation -Context $Context -Arguments @('fetch', $repository.RemoteName, '--prune') -Operation 'Fetching' | Out-Null
    $target = "$($repository.RemoteName)/$baseName"
    if ($options.DryRun) {
        Write-LogDryRun "git rebase --autostash $target"
        Complete-Step -Context $Context -Name $stepName -Detail "onto $target"
        return
    }
    $result = Invoke-GitCommand -Arguments @('rebase', '--autostash', $target) -WorkingDirectory $repository.Root
    if ($result.ExitCode -ne 0) {
        $files = @((Invoke-GitCommand -Arguments @('diff', '--name-only', '--diff-filter=U') -WorkingDirectory $repository.Root).Output)
        $details = @($files | ForEach-Object { "conflict: $_" })
        throw (New-ToolException -Message "The rebase onto $target stopped." -Hint 'Fix the files, git add them, then git rebase --continue. Or back out with: cf abort' -Details $details)
    }
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.DisplayBranch) onto $target"
}

# --- pull requests and issues ------------------------------------------------
function Remove-MergedBranchRemotely {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)]$PullRequest
    )
    $repository = $Context.Repository
    $headRepository = Get-OptionalProperty -InputObject $PullRequest.head -Name 'repo'
    $branch = [string]$PullRequest.head.ref
    if (-not $headRepository -or [string]$headRepository.full_name -ne "$($repository.Owner)/$($repository.Name)") {
        Write-LogDebug 'The pull request comes from a fork, so its branch is left alone.'
        return
    }
    if ((Get-ProtectedBranchNames -Repository $repository) -contains $branch) { return }

    $encodedRef = (($branch -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
    try {
        Invoke-GitHubApi -Method 'Delete' -Endpoint "repos/$($repository.Owner)/$($repository.Name)/git/refs/heads/$encodedRef" -Token $Context.Token.Value -Operation "Deleting '$branch' on GitHub" | Out-Null
        Write-LogInfo "deleted $branch on GitHub"
    }
    catch {
        Write-LogDebug "Remote branch delete: $($_.Exception.Message)"
        Write-LogInfo "$branch was already gone on GitHub"
    }
}

function Complete-MergedBranchLocally {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)]$PullRequest
    )
    $repository = $Context.Repository
    $branch = [string]$PullRequest.head.ref
    $default = $repository.DefaultBranch
    $current = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', '-q', 'HEAD') -WorkingDirectory $repository.Root

    try {
        if ($current -eq $branch) {
            Invoke-GitMutation -Context $Context -Arguments @('checkout', $default) -Operation "Switching to '$default'" | Out-Null
        }
        Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('pull', '--ff-only', '--prune', $repository.RemoteName, $default)) -Operation "Updating '$default'" | Out-Null
    }
    catch {
        Write-LogWarning "Merged on GitHub, but the local cleanup stopped: $($_.Exception.Message)"
        return
    }

    if (-not (Test-GitRefExists -Ref "refs/heads/$branch" -Root $repository.Root)) { return }
    $localTip = Get-GitOutputOrNull -Arguments @('rev-parse', "refs/heads/$branch") -WorkingDirectory $repository.Root
    if ($localTip -ne [string]$PullRequest.head.sha) {
        Write-LogWarning "Local '$branch' has commits that were not part of the pull request, so it was kept."
        return
    }
    Invoke-GitMutation -Context $Context -Arguments @('branch', '-D', $branch) -Operation "Deleting local '$branch'" | Out-Null
    Write-LogInfo "deleted local $branch"
}

function Invoke-QuickMerge {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Merge pull request'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($options.Values)
    if ($parsed.Number -gt 0) { $options.PrNumber = $parsed.Number }
    $method = Get-EffectiveMergeMethod -Options $options

    if ($options.DryRun) {
        Write-LogDryRun "PUT $GITHUB_API_BASE_URL/repos/$($repository.Owner)/$($repository.Name)/pulls/$(Format-TargetNumber $parsed.Number)/merge {merge_method=$method}"
        if (-not $options.KeepBranch) { Write-LogDryRun 'then delete the remote branch, switch to the default branch, pull, delete the local branch' }
        Complete-Step -Context $Context -Name $stepName -Detail "merge method: $method"
        return
    }

    $number = Resolve-PullRequestNumber -Context $Context
    $pullRequest = Get-PullRequestDetails -Context $Context -Number $number
    Add-ReportLink -Report $Context.Report -Label 'Pull Request' -Url $pullRequest.html_url

    if ($pullRequest.merged) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "#$number is already merged, tidying up"
    }
    else {
        if ("$($pullRequest.state)" -ne 'open') {
            throw (New-ToolException -Message "Pull request #$number is $($pullRequest.state), not open." -Hint 'Reopen it first with: ro')
        }
        if ($pullRequest.draft) {
            throw (New-ToolException -Message "Pull request #$number is a draft." -Hint 'Mark it ready for review on GitHub, then merge.')
        }
        Confirm-PullRequestMergeable -Context $Context -PullRequest $pullRequest -Number $number
        $rollup = Get-PullRequestCheckRollup -Context $Context -Sha $pullRequest.head.sha
        if ($rollup.Failed -gt 0) {
            $failedNames = @($rollup.Checks | Where-Object { $_.State -eq 'Failed' } | ForEach-Object { $_.Name })
            throw (New-ToolException -Message "Pull request #$number has $($rollup.Failed) failing check(s)." -Hint 'Fix them, push, and run wt to wait for green.' -Details $failedNames)
        }
        if ($rollup.Pending -gt 0 -and -not $options.Yes) {
            throw (New-ToolException -Message "Pull request #$number still has $($rollup.Pending) check(s) running." -Hint 'Wait with: wt   (or merge anyway with --yes)')
        }

        $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$number/merge"
        Invoke-GitHubMutation -Context $Context -Method 'Put' -Endpoint $endpoint -Body @{ merge_method = $method; sha = [string]$pullRequest.head.sha } -Operation "Merging pull request #$number" | Out-Null
        Complete-Step -Context $Context -Name $stepName -Detail "#$number merged ($method)"
    }

    if ($options.KeepBranch) { return }
    $cleanupStep = 'Tidy up branches'
    Enter-Step -Report $Context.Report -Name $cleanupStep
    Remove-MergedBranchRemotely -Context $Context -PullRequest $pullRequest
    Complete-MergedBranchLocally -Context $Context -PullRequest $pullRequest
    Complete-Step -Context $Context -Name $cleanupStep -Detail "back on '$($repository.DefaultBranch)'"
}

function Invoke-QuickComment {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Comment'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $text = Join-ShortcutWords -Words $parsed.Rest
    if (-not $text) { throw (New-ToolException -Message 'co needs the comment text.' -Hint 'Usage: co [number] looks good, merging') }

    $number = Resolve-QuickTargetNumber -Context $Context -Number $parsed.Number
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues/$(Format-TargetNumber $number)/comments"
    if (-not $Context.Options.DryRun) {
        $existingComment = @(Invoke-GitHubApi -Method 'Get' -Endpoint "$endpoint?per_page=100" -Token $Context.Token.Value -Operation 'Checking for an existing comment' | Where-Object { $null -ne $_ -and [string]$_.body -eq $text }) | Select-Object -First 1
        if ($existingComment) {
            if ($existingComment.html_url) { Add-ReportLink -Report $Context.Report -Label 'Comment' -Url ([string]$existingComment.html_url) }
            Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "same comment already exists on #$(Format-TargetNumber $number)"
            return
        }
    }
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{ body = $text } -Operation 'Posting the comment'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Comment' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail "on #$(Format-TargetNumber $number)"
}

function Set-QuickItemState {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][ValidateSet('open', 'closed')][string]$State
    )
    $stepName = if ($State -eq 'closed') { 'Close' } else { 'Reopen' }
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $number = Resolve-QuickTargetNumber -Context $Context -Number $parsed.Number
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues/$(Format-TargetNumber $number)"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint $endpoint -Body @{ state = $State } -Operation "Setting #$(Format-TargetNumber $number) to $State"
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Item' -Url $response.html_url }
    Complete-Step -Context $Context -Name $stepName -Detail "#$(Format-TargetNumber $number) is $State"
}

function Invoke-QuickClose { param([Parameter(Mandatory)]$Context) Set-QuickItemState -Context $Context -State 'closed' }
function Invoke-QuickReopen { param([Parameter(Mandatory)]$Context) Set-QuickItemState -Context $Context -State 'open' }

function Invoke-QuickLabel {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Add labels'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $labels = @(($parsed.Rest -join ',') -split '[,\s]+' | Where-Object { $_ } | Select-Object -Unique)
    if ($labels.Count -eq 0) { throw (New-ToolException -Message 'lb needs at least one label.' -Hint 'Usage: lb [number] bug,ui') }

    $number = Resolve-QuickTargetNumber -Context $Context -Number $parsed.Number
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues/$(Format-TargetNumber $number)/labels"
    Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{ labels = [string[]]$labels } -Operation 'Adding labels' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "#$(Format-TargetNumber $number): $($labels -join ', ')"
}

function Invoke-QuickReviewers {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Request reviewers'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $users = @(($parsed.Rest -join ',') -split '[,\s]+' | Where-Object { $_ } | ForEach-Object { $_.TrimStart('@') } | Select-Object -Unique)
    if ($users.Count -eq 0) { throw (New-ToolException -Message 'rr needs at least one GitHub username.' -Hint 'Usage: rr [number] alice bob') }

    $number = Resolve-QuickTargetNumber -Context $Context -Number $parsed.Number
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pulls/$(Format-TargetNumber $number)/requested_reviewers"
    Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{ reviewers = [string[]]$users } -Operation 'Requesting reviewers' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "#$(Format-TargetNumber $number): $($users -join ', ')"
}

function Invoke-QuickIssues {
    param([Parameter(Mandatory)]$Context)
    $repository = $Context.Repository
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/issues?state=open&per_page=30"
    $response = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Listing issues'
    $issues = @($response | Where-Object { $null -ne $_ -and $_.PSObject.Properties['number'] -and -not $_.PSObject.Properties['pull_request'] })

    Write-Host ''
    if ($issues.Count -eq 0) { Write-Host '  No open issues.' -ForegroundColor DarkGray; return }
    foreach ($issue in $issues) {
        $labels = @($issue.labels | ForEach-Object { $_.name }) -join ','
        $suffix = if ($labels) { "  [$labels]" } else { '' }
        Write-Host ('  #{0,-5} {1}{2}' -f $issue.number, $issue.title, $suffix)
    }
    Write-Host ''
}

function Get-WorkflowRunsForBranch {
    param([Parameter(Mandatory)]$Context)
    $repository = $Context.Repository
    $base = "repos/$($repository.Owner)/$($repository.Name)/actions/runs?per_page=10"
    $branch = $Context.TargetBranch
    if ($branch) {
        $response = Invoke-GitHubApi -Method 'Get' -Endpoint "$base&branch=$([uri]::EscapeDataString($branch))" -Token $Context.Token.Value -Operation 'Listing workflow runs'
        $runs = @(Get-OptionalProperty -InputObject $response -Name 'workflow_runs' | Where-Object { $null -ne $_ })
        if ($runs.Count -gt 0) { return $runs }
    }
    $response = Invoke-GitHubApi -Method 'Get' -Endpoint $base -Token $Context.Token.Value -Operation 'Listing workflow runs'
    return @(Get-OptionalProperty -InputObject $response -Name 'workflow_runs' | Where-Object { $null -ne $_ })
}

function Invoke-QuickRuns {
    param([Parameter(Mandatory)]$Context)
    $runs = @(Get-WorkflowRunsForBranch -Context $Context)
    Write-Host ''
    if ($runs.Count -eq 0) { Write-Host '  No workflow runs.' -ForegroundColor DarkGray; return }
    foreach ($run in $runs) {
        $outcome = if ($run.conclusion) { [string]$run.conclusion } else { [string]$run.status }
        $color = switch ($outcome) { 'success' { 'Green' } 'failure' { 'Red' } 'in_progress' { 'Yellow' } 'queued' { 'Yellow' } default { 'Gray' } }
        Write-Host ('  {0,-12}{1,-28}{2,-22}{3}' -f $outcome, $run.name, $run.head_branch, $run.id) -ForegroundColor $color
    }
    Write-Host ''
}

function Invoke-QuickRerun {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Re-run workflow'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    if ($Context.Options.DryRun) {
        Write-LogDryRun "POST $GITHUB_API_BASE_URL/repos/$($repository.Owner)/$($repository.Name)/actions/runs/<latest>/rerun-failed-jobs"
        Complete-Step -Context $Context -Name $stepName -Detail 'latest run on this branch'
        return
    }
    $run = Get-WorkflowRunsForBranch -Context $Context | Select-Object -First 1
    if (-not $run) { throw (New-ToolException -Message 'There are no workflow runs to re-run.') }

    if ("$($run.status)" -ne 'completed') {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "run $($run.id) is still $($run.status)"
        return
    }
    $failed = "$($run.conclusion)" -in @('failure', 'timed_out', 'cancelled')
    $suffix = if ($failed) { 'rerun-failed-jobs' } else { 'rerun' }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/actions/runs/$($run.id)/$suffix"
    Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{} -Operation 'Re-running the workflow' | Out-Null
    Add-ReportLink -Report $Context.Report -Label 'Run' -Url ([string]$run.html_url)
    $what = if ($failed) { 'failed jobs' } else { 'all jobs' }
    Complete-Step -Context $Context -Name $stepName -Detail "$($run.name) #$($run.id): $what"
}

function Invoke-QuickPages {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'GitHub Pages'
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $endpoint = "repos/$($repository.Owner)/$($repository.Name)/pages"
    if ($Context.Options.DryRun) {
        Write-LogDryRun "POST $GITHUB_API_BASE_URL/$endpoint {source: $($repository.DefaultBranch) /}"
        Complete-Step -Context $Context -Name $stepName -Detail "branch $($repository.DefaultBranch)"
        return
    }

    $site = $null
    try { $site = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Checking GitHub Pages' }
    catch { Write-LogDebug "Pages lookup: $($_.Exception.Message)" }

    $created = $false
    if (-not $site) {
        $body = @{ source = @{ branch = $repository.DefaultBranch; path = '/' } }
        $site = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body $body -Operation 'Enabling GitHub Pages'
        $created = $true
    }
    $url = [string](Get-OptionalProperty -InputObject $site -Name 'html_url')
    if (-not $url) { $url = "https://$($repository.Owner).github.io/$($repository.Name)/" }
    Add-ReportLink -Report $Context.Report -Label 'Site' -Url $url
    $detail = if ($created) { "enabled from $($repository.DefaultBranch); the first build takes a minute" } else { 'already enabled' }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

function Invoke-QuickVisibility {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Change visibility'
    $options = $Context.Options
    $repository = $Context.Repository
    Enter-Step -Report $Context.Report -Name $stepName

    $choice = (Get-FirstValueLowercase -Values $options.Values)
    if ($choice -notin @('public', 'private')) {
        throw (New-ToolException -Message 'vs needs public or private.' -Hint 'Usage: vs private')
    }
    if ($choice -eq 'public') {
        Confirm-DestructiveAction -Options $options -Description "Make $($repository.Owner)/$($repository.Name) public? Everyone will be able to read its code and history." -ConfirmationText 'public'
    }
    $endpoint = "repos/$($repository.Owner)/$($repository.Name)"
    Invoke-GitHubMutation -Context $Context -Method 'Patch' -Endpoint $endpoint -Body @{ private = ($choice -eq 'private') } -Operation 'Changing visibility' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$($repository.Owner)/$($repository.Name) is $choice"
}

# --- repositories ------------------------------------------------------------
function Invoke-QuickInit {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $report = $Context.Report
    $stepName = 'Initialize repository'
    Enter-Step -Report $report -Name $stepName

    $values = @($options.Values)
    $folderName = Split-Path -Leaf (Get-Location).ProviderPath
    $useWizard = ($values.Count -eq 0) -and (Test-CanPromptUser) -and (-not $options.DryRun) -and (-not $options.Yes)
    $wizard = $null
    if ($useWizard) {
        $wizard = Invoke-InitWizard -DefaultName $folderName -DefaultDescription ([string]$options.RepoDescription) -DefaultPublic ([bool]$options.RepoPublic)
        if ($null -eq $wizard) {
            Write-LogWarning 'Cancelled. Nothing was created.'
            Complete-Step -Context $Context -Name $stepName -Detail 'cancelled'
            return
        }
    }

    $rawName = if ($wizard) { $wizard.Name } elseif ($values.Count -gt 0) { [string]$values[0] } else { $folderName }
    $name = ($rawName -replace '[^A-Za-z0-9._-]+', '-').Trim('-')
    if (-not $name -or $name.Length -gt 100) {
        throw (New-ToolException -Message "'$rawName' cannot be used as a repository name." -Hint 'Usage: in my-project   (letters, digits, ., _, -)')
    }
    $requestedTemplates = if ($wizard) { @($wizard.Templates) } else { @($values | Select-Object -Skip 1) }
    $templateNames = @('base') + @(Get-IgnoreRulesForTemplates -Names $requestedTemplates | Where-Object { $_ -ne 'base' })
    $description = if ($wizard) { [string]$wizard.Description } else { [string]$options.RepoDescription }

    $workDirectory = [System.IO.Path]::GetFullPath((Get-Location).ProviderPath)
    $existingRoot = $Context.Repository.Root
    if ($existingRoot) {
        $normalizedRoot = [System.IO.Path]::GetFullPath($existingRoot)
        if (-not $normalizedRoot.TrimEnd('\', '/').Equals($workDirectory.TrimEnd('\', '/'), [System.StringComparison]::OrdinalIgnoreCase)) {
            throw (New-ToolException -Message "This folder is inside another repository ($normalizedRoot)." -Hint 'Run in from that repository root, or from a new empty folder.')
        }
        if (Get-GitOutputOrNull -Arguments @('config', '--get', "remote.$DEFAULT_REMOTE_NAME.url") -WorkingDirectory $existingRoot) {
            throw (New-ToolException -Message 'This repository already has an origin remote.' -Hint 'Use sh or c to publish changes instead.')
        }
    }

    $visibility = if ($wizard) { $wizard.Visibility } elseif ($options.RepoPublic) { 'public' } else { 'private' }
    if ($options.DryRun) {
        if (-not $existingRoot) { Write-LogDryRun 'git init (branch main)' }
        Write-LogDryRun "write README.md and .gitignore ($($templateNames -join ', ')) if missing"
        Write-LogDryRun "POST $GITHUB_API_BASE_URL/user/repos {name=$name, private=$($visibility -eq 'private')}"
        Write-LogDryRun 'git remote add origin <clone url> ; git add -A ; git commit "chore: initial commit" ; git push -u origin main'
        Complete-Step -Context $Context -Name $stepName -Detail "$name ($visibility)"
        return
    }

    # Create the remote first, so a taken name fails before anything local changes.
    $login = Get-AuthenticatedLogin -Context $Context
    $created = $null
    $existing = $null
    try { $existing = Invoke-GitHubApi -Method 'Get' -Endpoint "repos/$login/$name" -Token $Context.Token.Value -Operation 'Checking whether the repository exists' }
    catch { Write-LogDebug "Repository lookup: $($_.Exception.Message)" }
    if ($existing) {
        Write-LogWarning "$login/$name already exists on GitHub, so it will be connected instead of created."
        $created = $existing
    }
    else {
        $body = @{ name = $name; private = ($visibility -eq 'private'); auto_init = $false }
        if ($description) { $body.description = $description }
        $created = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'user/repos' -Body $body -Operation 'Creating the repository'
    }
    $cloneUrl = [string]$created.clone_url
    Add-ReportLink -Report $report -Label 'Repository' -Url ([string]$created.html_url)

    if (-not $existingRoot) {
        Invoke-GitMutation -Context $Context -Arguments @('init') -Operation 'Initializing the repository' | Out-Null
        Invoke-GitMutation -Context $Context -Arguments @('symbolic-ref', 'HEAD', 'refs/heads/main') -Operation 'Naming the branch main' | Out-Null
    }
    $Context.Repository.Root = $workDirectory

    $readmePath = Join-Path $workDirectory 'README.md'
    if (-not (Get-ChildItem -LiteralPath $workDirectory -Filter 'README*' -File -ErrorAction SilentlyContinue)) {
        $readmeText = "# $name`n"
        if ($description) { $readmeText += "`n$description`n" }
        [System.IO.File]::WriteAllText($readmePath, $readmeText, [System.Text.UTF8Encoding]::new($false))
    }
    $null = Add-GitIgnoreRules -Root $workDirectory -TemplateNames $templateNames

    Invoke-GitMutation -Context $Context -Arguments @('remote', 'add', $DEFAULT_REMOTE_NAME, $cloneUrl) -Operation 'Adding origin' | Out-Null
    Invoke-GitMutation -Context $Context -Arguments @('add', '-A', '--', '.', ":(exclude,glob)**/$ENV_FILE_NAME") -Operation 'Staging files' | Out-Null
    Confirm-NoSecretsStaged -Context $Context

    if (Test-HasStagedChanges -Context $Context) {
        $initialMessage = "chore: initial commit`n`nv1.0.0`n`nwhy:`n- start the repository with the selected template"
        $commitArguments = @(Get-GitIdentityArguments -Context $Context) + @('commit', '-m', $initialMessage)
        Invoke-GitMutation -Context $Context -Arguments $commitArguments -Operation 'Making the first commit' | Out-Null
    }
    $branch = Get-GitOutputOrNull -Arguments @('symbolic-ref', '--short', '-q', 'HEAD') -WorkingDirectory $workDirectory
    if (-not $branch) { $branch = 'main' }
    Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('push', '--set-upstream', $DEFAULT_REMOTE_NAME, $branch)) -Operation "Pushing '$branch'" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$login/$name ($visibility), pushed '$branch'"
}

function Invoke-QuickClone {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Clone'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $values = @($options.Values)
    $reference = Get-RequiredWord -Words $values -Index 0 -Usage 'cn owner/repo [folder]'
    $defaultOwner = if ($Context.Account) { [string](Get-OptionalProperty -InputObject $Context.Account -Name 'login') } else { '' }
    $coordinates = ConvertFrom-RepositoryReference -Text $reference -DefaultOwner $defaultOwner
    $folder = if ($values.Count -gt 1) { [string]$values[1] } else { $coordinates.Name }
    $url = "$GITHUB_WEB_BASE_URL/$($coordinates.Owner)/$($coordinates.Name).git"

    Invoke-GitNetworkMutation -Context $Context -Arguments ($GIT_NETWORK_OPTIONS + @('clone', $url, $folder)) -Operation "Cloning $($coordinates.Owner)/$($coordinates.Name)" | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$($coordinates.Owner)/$($coordinates.Name) -> $folder"
    if (-not $options.DryRun) { Write-LogInfo "Next: cd $folder" }
}

function Invoke-QuickFork {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Fork'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $reference = [string](@($options.Values) | Select-Object -First 1)
    if ($reference) {
        $coordinates = ConvertFrom-RepositoryReference -Text $reference
    }
    else {
        $repository = Get-RepositoryContext -AllowNoRemote
        if (-not $repository.Owner) {
            throw (New-ToolException -Message 'fk needs a repository to fork.' -Hint 'Usage: fk owner/repo (or run it inside a clone)')
        }
        $coordinates = @{ Owner = $repository.Owner; Name = $repository.Name }
    }
    $endpoint = "repos/$($coordinates.Owner)/$($coordinates.Name)/forks"
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint $endpoint -Body @{} -Operation 'Forking'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Fork' -Url ([string]$response.html_url) }
    $detail = if ($response) { [string]$response.full_name } else { "$($coordinates.Owner)/$($coordinates.Name)" }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
    if ($response) { Write-LogInfo "GitHub copies the code in the background. Clone it with: cn $($response.full_name)" }
}

function Invoke-QuickRepos {
    param([Parameter(Mandatory)]$Context)
    $parsed = Get-ShortcutNumberAndRest -Words @($Context.Options.Values)
    $limit = if ($parsed.Number -gt 0) { [Math]::Min($parsed.Number, 100) } else { 30 }
    $endpoint = "user/repos?per_page=$limit&sort=updated&affiliation=owner,collaborator,organization_member"
    $response = Invoke-GitHubApi -Method 'Get' -Endpoint $endpoint -Token $Context.Token.Value -Operation 'Listing repositories'
    $repositories = @($response | Where-Object { $null -ne $_ -and $_.PSObject.Properties['full_name'] })

    Write-Host ''
    if ($repositories.Count -eq 0) { Write-Host '  No repositories.' -ForegroundColor DarkGray; return }
    foreach ($item in $repositories) {
        $visibility = if ($item.private) { 'private' } else { 'public' }
        $color = if ($item.private) { 'Yellow' } else { 'Gray' }
        $updated = ([string]$item.updated_at).Split('T')[0]
        Write-Host ('  {0,-40}{1,-9}{2}' -f $item.full_name, $visibility, $updated) -ForegroundColor $color
    }
    Write-Host ''
}

function Invoke-QuickRepoDelete {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Delete repository'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $reference = Get-RequiredWord -Words @($options.Values) -Index 0 -Usage 'rd owner/repo'
    $defaultOwner = Get-AuthenticatedLogin -Context $Context
    $coordinates = ConvertFrom-RepositoryReference -Text $reference -DefaultOwner ([string]$defaultOwner)
    $fullName = "$($coordinates.Owner)/$($coordinates.Name)"

    Confirm-DestructiveAction -Options $options -Description "Permanently delete $fullName on GitHub, with all its issues and pull requests?" -ConfirmationText $fullName
    Invoke-GitHubMutation -Context $Context -Method 'Delete' -Endpoint "repos/$fullName" -Body @{} -Operation 'Deleting the repository' | Out-Null
    Complete-Step -Context $Context -Name $stepName -Detail "$fullName deleted"
}

function Invoke-QuickGist {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Create gist'
    $options = $Context.Options
    Enter-Step -Report $Context.Report -Name $stepName

    $paths = @($options.Values)
    if ($paths.Count -eq 0) { throw (New-ToolException -Message 'gi needs at least one file.' -Hint 'Usage: gi index.html [--public]') }

    $files = @{}
    foreach ($path in $paths) {
        $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($path)
        if (-not (Test-Path -LiteralPath $resolved -PathType Leaf)) {
            throw (New-ToolException -Message "'$path' is not a file." -Hint 'Gists take individual files, not folders.')
        }
        $content = [System.IO.File]::ReadAllText($resolved)
        if ([string]::IsNullOrWhiteSpace($content)) {
            throw (New-ToolException -Message "'$path' is empty, and GitHub rejects empty gist files.")
        }
        $files[(Split-Path -Leaf $resolved)] = @{ content = $content }
    }
    $body = @{ description = (@($files.Keys | Sort-Object) -join ', '); public = [bool]$options.RepoPublic; files = $files }
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'gists' -Body $body -Operation 'Creating the gist'
    if ($response) { Add-ReportLink -Report $Context.Report -Label 'Gist' -Url ([string]$response.html_url) }
    $visibility = if ($options.RepoPublic) { 'public' } else { 'secret' }
    Complete-Step -Context $Context -Name $stepName -Detail "$($files.Count) file(s), $visibility"
}


function Test-LauncherInstalled {
    $profilePath = if ($PROFILE) { [string]$PROFILE.CurrentUserAllHosts } else { '' }
    if (-not $profilePath -or -not (Test-Path -LiteralPath $profilePath -PathType Leaf)) { return $false }
    return [System.IO.File]::ReadAllText($profilePath).Contains($PROFILE_BLOCK_START)
}

function Request-LauncherInstall {
    param([string]$PlannedAction)
    if ($PlannedAction -eq 'ins') { return }
    if ($env:GH_TOOL_NO_LAUNCHER_PROMPT -eq '1') { return }
    if (-not (Test-CanPromptUser)) { return }
    if ((Get-ToolSetting -Name 'launcherOffered') -eq 'yes') { return }

    $state = Read-ToolState
    $state.settings['launcherOffered'] = 'yes'
    Save-ToolState -State $state
    if (Test-LauncherInstalled) { return }

    Write-Host ''
    Write-Host "  Short command available: install 'g' so you can type  g sh fix login  instead of  .\gh-tool.ps1 sh fix login" -ForegroundColor Cyan
    Write-Host '  It adds one marked block to your PowerShell profile (remove it any time with: ins remove).' -ForegroundColor DarkGray
    $answer = Read-Host '  Install it now? [Y/n]'
    if ($answer.Trim() -match '^(n|no)$') {
        Write-Host '  Skipped. Run "ins" whenever you want it.' -ForegroundColor DarkGray
        return
    }
    & $script:ToolEntryPath ins
    Write-Host '  Open a new PowerShell window, then use: g h' -ForegroundColor Green
}

# ---- module: 16-repo-config.ps1 ----
# ----------------------------------------------------------------------------
# Per-repository settings (.gh-tool.json), pre-commit checks, and the large-file guard
# ----------------------------------------------------------------------------
# .gh-tool.json lives at the repository root and may hold:
#   { "mergeMethod": "squash",
#     "protectedBranches": ["main", "release"],
#     "maxFileMegabytes": 10,
#     "preCommit": ["npm test", "npm run lint"] }
# Repository settings win over the tool-wide settings of the cfg verb.
$REPOSITORY_CONFIG_FILE_NAME = '.gh-tool.json'
$DISCOURAGED_PATH_PATTERNS = @('(^|/)node_modules/', '(^|/)\.venv/', '(^|/)venv/', '(^|/)__pycache__/', '(^|/)\.vs/', '(^|/)bin/Debug/', '(^|/)obj/')
$BYTES_PER_MEGABYTE = 1048576
$script:RepositoryConfigCache = @{}

function Get-CurrentRepositoryRoot {
    $root = Get-GitOutputOrNull -Arguments @('rev-parse', '--show-toplevel')
    if ($root) { return [string]$root }
    return $null
}

function Read-RepositoryConfig {
    param([string]$Root)
    if (-not $Root) { return $null }
    if ($script:RepositoryConfigCache.ContainsKey($Root)) { return $script:RepositoryConfigCache[$Root] }

    $path = Join-Path $Root $REPOSITORY_CONFIG_FILE_NAME
    $config = $null
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        try { $config = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json }
        catch { throw (New-ToolException -Message "$REPOSITORY_CONFIG_FILE_NAME is not valid JSON: $($_.Exception.Message)" -Hint "Fix the file at $path.") }
    }
    $script:RepositoryConfigCache[$Root] = $config
    return $config
}

function Get-RepositoryConfigValue {
    param([Parameter(Mandatory)][string]$Name)
    $config = Read-RepositoryConfig -Root (Get-CurrentRepositoryRoot)
    if (-not $config) { return $null }
    return (Get-OptionalProperty -InputObject $config -Name $Name)
}

function Get-MaximumFileBytes {
    $configured = Get-RepositoryConfigValue -Name 'maxFileMegabytes'
    if (-not $configured) { $configured = Get-ToolSetting -Name 'maxFileMegabytes' }
    $megabytes = 0.0
    if (-not [double]::TryParse([string]$configured, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$megabytes) -or $megabytes -le 0) {
        $megabytes = 5.0
    }
    return [long]($megabytes * $BYTES_PER_MEGABYTE)
}

function Get-OversizedStagedFiles {
    param([Parameter(Mandatory)]$Context)
    $root = $Context.Repository.Root
    $limit = Get-MaximumFileBytes
    $staged = @((Invoke-GitCommand -Arguments @('diff', '--cached', '--name-only', '--diff-filter=ACMR') -WorkingDirectory $root).Output | Where-Object { $_ })
    $problems = [System.Collections.Generic.List[string]]::new()
    foreach ($file in $staged) {
        $normalized = ($file -replace '\\', '/').Trim('"')
        foreach ($pattern in $DISCOURAGED_PATH_PATTERNS) {
            if ($normalized -match $pattern) { $problems.Add("$normalized  (build or dependency folder)"); break }
        }
        $fullPath = Join-Path $root $normalized
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { continue }
        $size = ([System.IO.FileInfo]$fullPath).Length
        if ($size -gt $limit) { $problems.Add(('{0}  ({1:N1} MB, limit {2:N1} MB)' -f $normalized, ($size / $BYTES_PER_MEGABYTE), ($limit / $BYTES_PER_MEGABYTE))) }
    }
    return @($problems)
}

function Confirm-NoLargeFilesStaged {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.AllowLarge) { return }
    $problems = @(Get-OversizedStagedFiles -Context $Context)
    if ($problems.Count -eq 0) { return }
    throw (New-ToolException -Message "$($problems.Count) staged file(s) look too big or do not belong in git." -Hint 'Add them to .gitignore (ig node), unstage them (us <path>), or commit anyway with --allow-large.' -Details $problems)
}

function Get-PreCommitCommands {
    $configured = Get-RepositoryConfigValue -Name 'preCommit'
    if (-not $configured) { return @() }
    return @($configured | Where-Object { $_ } | ForEach-Object { [string]$_ })
}

function Get-CommandsFingerprint {
    param([Parameter(Mandatory)][string[]]$Commands)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes(($Commands -join "`n"))
    $hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
    return ([System.BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
}

function Confirm-PreCommitCommandsTrusted {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string[]]$Commands
    )
    # A cloned repository could ship any command in .gh-tool.json, so the user approves the exact list once.
    $key = Get-RepositoryKey -Repository $Context.Repository
    $fingerprint = Get-CommandsFingerprint -Commands $Commands
    $state = Read-ToolState
    if ($key -and $state.trustedChecks.ContainsKey($key) -and $state.trustedChecks[$key] -eq $fingerprint) { return }

    $description = "$REPOSITORY_CONFIG_FILE_NAME wants to run before every commit: " + ($Commands -join ' ; ')
    if (-not $Context.Options.Yes) {
        if (-not (Test-CanPromptUser)) {
            throw (New-ToolException -Message "Confirmation needed: $description" -Hint 'Approve it once in a terminal, or pass --yes, or skip with --skip-checks.')
        }
        Write-LogWarning $description
        $answer = Read-Host 'Trust and run these commands? [y/N]'
        if ($answer.Trim() -notmatch '^(y|yes)$') {
            throw (New-ToolException -Message 'Pre-commit checks were not approved.' -Hint 'Skip them with --skip-checks.')
        }
    }
    if ($key) {
        $state.trustedChecks[$key] = $fingerprint
        Save-ToolState -State $state
    }
}

function Invoke-PreCommitChecks {
    param([Parameter(Mandatory)]$Context)
    if ($Context.Options.SkipChecks) { return }
    $commands = @(Get-PreCommitCommands)
    if ($commands.Count -eq 0) { return }

    if ($Context.Options.DryRun) {
        foreach ($command in $commands) { Write-LogDryRun "pre-commit check: $command" }
        return
    }
    Confirm-PreCommitCommandsTrusted -Context $Context -Commands $commands

    $shellPath = (Get-Process -Id $PID).Path
    foreach ($command in $commands) {
        Write-LogInfo "Check: $command"
        Push-Location -LiteralPath $Context.Repository.Root
        try {
            & $shellPath -NoProfile -Command $command
            $exitCode = $LASTEXITCODE
        }
        finally { Pop-Location }
        if ($exitCode -ne 0) {
            throw (New-ToolException -Message "Pre-commit check failed (exit $exitCode): $command" -Hint 'Fix it and try again, or skip the checks once with --skip-checks.')
        }
    }
}

# ---- module: 17-undo-journal.ps1 ----
# ----------------------------------------------------------------------------
# oops: undo the last thing this tool did in a repository
# ----------------------------------------------------------------------------
# Before a risky action the tool records where every local branch pointed, and (for restore)
# a safety copy of the uncommitted work. oops moves the branch back, brings deleted branches
# back, and re-applies discarded changes. It cannot take back a push or a change on GitHub.
$JOURNAL_FILE_NAME = 'gh-tool.journal.json'
$JOURNAL_MAX_ENTRIES = 30
$JOURNALED_ACTIONS = @('undo', 'delbranch', 'cleanup', 'rebase', 'pull', 'revert', 'merge', 'amend', 'stack')

function Get-JournalPath {
    return (Join-Path (Get-ToolDirectory) $JOURNAL_FILE_NAME)
}

function Read-Journal {
    $path = Get-JournalPath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return @() }
    try { return @([System.IO.File]::ReadAllText($path) | ConvertFrom-Json | ForEach-Object { $_ }) }
    catch {
        Write-LogWarning "Ignoring unreadable ${JOURNAL_FILE_NAME}: $($_.Exception.Message)"
        return @()
    }
}

function Save-Journal {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Entries)
    $kept = @($Entries | Select-Object -Last $JOURNAL_MAX_ENTRIES)
    $json = ConvertTo-Json -InputObject $kept -Depth 6
    [System.IO.File]::WriteAllText((Get-JournalPath), $json + [Environment]::NewLine, [System.Text.UTF8Encoding]::new($false))
}

function Get-LocalBranchTips {
    param([Parameter(Mandatory)][string]$Root)
    $tips = [ordered]@{}
    $lines = @((Invoke-GitCommand -Arguments @('for-each-ref', 'refs/heads', '--format=%(refname:short) %(objectname)') -WorkingDirectory $Root).Output)
    foreach ($line in $lines) {
        $parts = ([string]$line).Trim() -split ' '
        if ($parts.Count -eq 2) { $tips[$parts[0]] = $parts[1] }
    }
    return $tips
}

function New-SafetyStashCommit {
    param([Parameter(Mandatory)][string]$Root)
    $result = Invoke-GitCommand -Arguments @('stash', 'create') -WorkingDirectory $Root
    if ($result.ExitCode -ne 0) { return '' }
    return ([string](@($result.Output) | Select-Object -First 1)).Trim()
}

function Save-ActionSnapshot {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Action,
        [switch]$IncludeSafetyStash
    )
    if ($Context.Options.DryRun) { return }
    $root = $Context.Repository.Root
    try {
        $head = Get-GitOutputOrNull -Arguments @('rev-parse', '--verify', '--quiet', 'HEAD') -WorkingDirectory $root
        $entry = [ordered]@{
            time        = [datetime]::UtcNow.ToString('o')
            root        = [string]$root
            action      = $Action
            branch      = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)
            head        = [string]$head
            tips        = Get-LocalBranchTips -Root $root
            safetyStash = if ($IncludeSafetyStash) { New-SafetyStashCommit -Root $root } else { '' }
        }
        Save-Journal -Entries (@(Read-Journal) + [pscustomobject]$entry)
    }
    catch { Write-LogDebug "Undo snapshot not saved: $($_.Exception.Message)" }
}

function Get-RepositoryJournal {
    param([Parameter(Mandatory)][string]$Root)
    return @(Read-Journal | Where-Object { [string]$_.root -eq $Root })
}

function Get-UndoPlan {
    param(
        [Parameter(Mandatory)]$Entry,
        [Parameter(Mandatory)]$Context
    )
    $root = $Context.Repository.Root
    $plan = [System.Collections.Generic.List[object]]::new()
    $currentTips = Get-LocalBranchTips -Root $root
    $currentBranch = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)

    foreach ($property in $Entry.tips.PSObject.Properties) {
        $branch = [string]$property.Name
        $oldTip = [string]$property.Value
        if (-not $currentTips.Contains($branch)) {
            $plan.Add([pscustomobject]@{ Kind = 'recreate'; Branch = $branch; Sha = $oldTip; Text = "bring back branch '$branch' at $($oldTip.Substring(0, 7))" })
        }
    }
    if ($Entry.branch -and $Entry.head -and $currentTips.Contains([string]$Entry.branch) -and $currentTips[[string]$Entry.branch] -ne [string]$Entry.head) {
        if ($currentBranch -ne [string]$Entry.branch) {
            throw (New-ToolException -Message "That action happened on '$($Entry.branch)' and you are on '$currentBranch'." -Hint "Switch first: br $($Entry.branch)")
        }
        $plan.Add([pscustomobject]@{ Kind = 'move'; Branch = $Entry.branch; Sha = [string]$Entry.head; Text = "move '$($Entry.branch)' back to $(([string]$Entry.head).Substring(0, 7)) (your changes stay staged)" })
    }
    if ($Entry.safetyStash) {
        $plan.Add([pscustomobject]@{ Kind = 'stash'; Branch = ''; Sha = [string]$Entry.safetyStash; Text = 'bring back the uncommitted changes that were discarded' })
    }
    return @($plan)
}

function Invoke-UndoPlanStep {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)]$Step
    )
    switch ($Step.Kind) {
        'recreate' { Invoke-GitMutation -Context $Context -Arguments @('branch', $Step.Branch, $Step.Sha) -Operation "Recreating '$($Step.Branch)'" | Out-Null }
        'move' { Invoke-GitMutation -Context $Context -Arguments @('reset', '--soft', $Step.Sha) -Operation "Moving '$($Step.Branch)' back" | Out-Null }
        'stash' { Invoke-GitMutation -Context $Context -Arguments @('stash', 'apply', $Step.Sha) -Operation 'Re-applying discarded changes' | Out-Null }
    }
}

function Show-RepositoryJournal {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Entries)
    Write-Host ''
    if (@($Entries).Count -eq 0) { Write-Host '  Nothing recorded for this repository yet.' -ForegroundColor DarkGray; return }
    $recent = @($Entries | Select-Object -Last 8)
    [array]::Reverse($recent)
    foreach ($entry in $recent) {
        $when = ([datetime]::Parse([string]$entry.time, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind)).ToLocalTime().ToString('yyyy-MM-dd HH:mm')
        Write-Host ('  {0}  {1,-10}{2}' -f $when, $entry.action, $entry.branch)
    }
}

function Invoke-QuickOops {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Undo last action'
    $root = $Context.Repository.Root
    $entries = @(Get-RepositoryJournal -Root $root)

    if ([string](@($Context.Options.Values) | Select-Object -First 1) -eq 'list') {
        Show-RepositoryJournal -Entries $entries
        $Context.Report.Quiet = $true
        return
    }

    Enter-Step -Report $Context.Report -Name $stepName
    if ($entries.Count -eq 0) {
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail 'nothing to undo in this repository'
        return
    }
    $entry = $entries[-1]
    $plan = @(Get-UndoPlan -Entry $entry -Context $Context)
    if ($plan.Count -eq 0) {
        Save-Journal -Entries @(Read-Journal | Where-Object { $_.time -ne $entry.time -or $_.root -ne $entry.root })
        Write-StepResult -Report $Context.Report -Name $stepName -Outcome 'Skipped' -Detail "'$($entry.action)' left nothing to undo"
        return
    }

    Write-LogInfo "Undoing '$($entry.action)':"
    foreach ($step in $plan) { Write-Host "  - $($step.Text)" }
    Write-Host '  A push or a change already made on GitHub is not undone.' -ForegroundColor DarkGray
    Confirm-DestructiveAction -Options $Context.Options -Description "oops will $((@($plan | ForEach-Object { $_.Text }) -join '; '))."
    foreach ($step in $plan) { Invoke-UndoPlanStep -Context $Context -Step $step }

    if (-not $Context.Options.DryRun) {
        Save-Journal -Entries @(Read-Journal | Where-Object { $_.time -ne $entry.time -or $_.root -ne $entry.root })
    }
    Complete-Step -Context $Context -Name $stepName -Detail "reverted '$($entry.action)'"
}

# ---- module: 18-release-bump.ps1 ----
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

# ---- module: 19-picker-stack-multirepo.ps1 ----
# ----------------------------------------------------------------------------
# pk (numbered picker), sk (stacked branches), mr (the same read-only verb in many repositories)
# ----------------------------------------------------------------------------
$STACK_PARENT_KEY = 'ghtoolparent'
$STACK_BASE_KEY = 'ghtoolbase'
$MULTI_REPOSITORY_VERBS = @('st', 'lo', 'bl', 'sy', 'pl', 'sc', 'df', 'sl')
$MAX_MULTI_REPOSITORIES = 50

# --- picker --------------------------------------------------------------------
function Read-NumberedChoice {
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][string[]]$Labels
    )
    if (-not (Test-CanPromptUser)) {
        throw (New-ToolException -Message 'The picker needs a terminal to ask you.' -Hint 'Run it yourself, or use the direct verbs (br, ck, sp).')
    }
    Write-Host ''
    Write-Host "  $Title" -ForegroundColor Cyan
    for ($index = 0; $index -lt $Labels.Count; $index++) { Write-Host ('  {0,2}) {1}' -f ($index + 1), $Labels[$index]) }
    $answer = Read-Host '  Number (blank cancels)'
    if ([string]::IsNullOrWhiteSpace($answer)) { return -1 }
    $number = 0
    if (-not [int]::TryParse($answer.Trim(), [ref]$number) -or $number -lt 1 -or $number -gt $Labels.Count) {
        throw (New-ToolException -Message "'$answer' is not one of the numbers shown.")
    }
    return ($number - 1)
}

function Invoke-PickBranch {
    param([Parameter(Mandatory)]$Context)
    $format = '--format=%(refname:short)|%(committerdate:relative)|%(subject)'
    $rows = @((Invoke-GitCommand -Arguments @('for-each-ref', '--sort=-committerdate', 'refs/heads', $format) -WorkingDirectory $Context.Repository.Root).Output | Where-Object { $_ })
    if ($rows.Count -eq 0) { throw (New-ToolException -Message 'There are no local branches.') }
    $names = @($rows | ForEach-Object { ([string]$_).Split('|')[0] })
    $labels = @($rows | ForEach-Object { $p = ([string]$_).Split('|', 3); '{0,-28}{1,-16}{2}' -f $p[0], $p[1], $p[2] })
    $index = Read-NumberedChoice -Title 'Switch to which branch?' -Labels $labels
    if ($index -lt 0) { return 'cancelled' }
    Invoke-GitMutation -Context $Context -Arguments @('switch', $names[$index]) -Operation "Switching to '$($names[$index])'" | Out-Null
    return "on '$($names[$index])'"
}

function Invoke-PickStash {
    param([Parameter(Mandatory)]$Context)
    $rows = @((Invoke-GitCommand -Arguments @('stash', 'list', '--format=%gd|%cr|%gs') -WorkingDirectory $Context.Repository.Root).Output | Where-Object { $_ })
    if ($rows.Count -eq 0) { throw (New-ToolException -Message 'There are no stashes.') }
    $references = @($rows | ForEach-Object { ([string]$_).Split('|')[0] })
    $labels = @($rows | ForEach-Object { $p = ([string]$_).Split('|', 3); '{0,-12}{1,-16}{2}' -f $p[0], $p[1], $p[2] })
    $index = Read-NumberedChoice -Title 'Which stash?' -Labels $labels
    if ($index -lt 0) { return 'cancelled' }
    $reference = $references[$index]

    $action = (Read-Host '  a = apply (keep it), p = pop (apply and remove), d = drop').Trim().ToLowerInvariant()
    switch ($action) {
        'a' { Invoke-GitMutation -Context $Context -Arguments @('stash', 'apply', $reference) -Operation 'Applying the stash' | Out-Null; return "applied $reference" }
        'p' { Invoke-GitMutation -Context $Context -Arguments @('stash', 'pop', $reference) -Operation 'Popping the stash' | Out-Null; return "popped $reference" }
        'd' {
            Confirm-DestructiveAction -Options $Context.Options -Description "Dropping $reference deletes that stash for good."
            Invoke-GitMutation -Context $Context -Arguments @('stash', 'drop', $reference) -Operation 'Dropping the stash' | Out-Null
            return "dropped $reference"
        }
        default { return 'cancelled' }
    }
}

function Invoke-QuickPick {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Pick'
    Enter-Step -Report $Context.Report -Name $stepName
    $kind = (Get-FirstValueLowercase -Values $Context.Options.Values)
    if (-not $kind) { $kind = 'branches' }
    $detail = switch -Regex ($kind) {
        '^b' { Invoke-PickBranch -Context $Context }
        '^s' { Invoke-PickStash -Context $Context }
        default { throw (New-ToolException -Message "Cannot pick '$kind'." -Hint 'Use: pk branches | pk stashes') }
    }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

# --- stacked branches ----------------------------------------------------------
function Get-StackParent {
    param([Parameter(Mandatory)][string]$Root, [Parameter(Mandatory)][string]$Branch)
    return [string](Get-GitOutputOrNull -Arguments @('config', '--get', "branch.$Branch.$STACK_PARENT_KEY") -WorkingDirectory $Root)
}

function Get-StackMap {
    param([Parameter(Mandatory)][string]$Root)
    $children = @{}
    $branches = @((Invoke-GitCommand -Arguments @('for-each-ref', 'refs/heads', '--format=%(refname:short)') -WorkingDirectory $Root).Output | Where-Object { $_ })
    foreach ($branch in $branches) {
        $parent = Get-StackParent -Root $Root -Branch $branch
        if (-not $parent) { continue }
        if (-not $children.ContainsKey($parent)) { $children[$parent] = [System.Collections.Generic.List[string]]::new() }
        $children[$parent].Add($branch)
    }
    return $children
}

function Write-StackTree {
    param(
        [Parameter(Mandatory)][hashtable]$Children,
        [Parameter(Mandatory)][string]$Branch,
        [Parameter(Mandatory)][string]$CurrentBranch,
        [int]$Depth = 0
    )
    $marker = if ($Branch -eq $CurrentBranch) { '*' } else { ' ' }
    Write-Host ('  {0}{1} {2}' -f ('  ' * $Depth), $marker, $Branch)
    if (-not $Children.ContainsKey($Branch)) { return }
    foreach ($child in $Children[$Branch]) { Write-StackTree -Children $Children -Branch $child -CurrentBranch $CurrentBranch -Depth ($Depth + 1) }
}

function Show-Stack {
    param([Parameter(Mandatory)]$Context)
    $root = $Context.Repository.Root
    $children = Get-StackMap -Root $root
    $current = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)
    Write-Host ''
    if ($children.Count -eq 0) {
        Write-Host '  No stacked branches yet. Start one with: sk <name>' -ForegroundColor DarkGray
        return
    }
    $roots = @($children.Keys | Where-Object { -not (Get-StackParent -Root $root -Branch $_) })
    foreach ($stackRoot in $roots) { Write-StackTree -Children $children -Branch $stackRoot -CurrentBranch $current }
}

function New-StackedBranch {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Name)
    $root = $Context.Repository.Root
    $parent = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)
    if (-not $parent) { throw (New-ToolException -Message 'Stack from a branch, not a detached HEAD.') }
    $parentTip = [string](Get-GitOutputOrNull -Arguments @('rev-parse', $parent) -WorkingDirectory $root)

    Invoke-GitMutation -Context $Context -Arguments @('switch', '-c', $Name) -Operation "Creating '$Name'" | Out-Null
    Invoke-GitMutation -Context $Context -Arguments @('config', "branch.$Name.$STACK_PARENT_KEY", $parent) -Operation 'Recording the parent' | Out-Null
    Invoke-GitMutation -Context $Context -Arguments @('config', "branch.$Name.$STACK_BASE_KEY", $parentTip) -Operation 'Recording the base' | Out-Null
    return "'$Name' stacked on '$parent'"
}

function Sync-StackBranch {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Parent, [Parameter(Mandatory)][string]$Branch)
    $root = $Context.Repository.Root
    $base = [string](Get-GitOutputOrNull -Arguments @('config', '--get', "branch.$Branch.$STACK_BASE_KEY") -WorkingDirectory $root)
    $parentTip = [string](Get-GitOutputOrNull -Arguments @('rev-parse', $Parent) -WorkingDirectory $root)
    if ($base -eq $parentTip) { return $false }

    $arguments = if ($base) { @('rebase', '--onto', $Parent, $base, $Branch) } else { @('rebase', $Parent, $Branch) }
    if ($Context.Options.DryRun) { Write-LogDryRun ('git ' + ($arguments -join ' ')); return $true }

    $result = Invoke-GitCommand -Arguments $arguments -WorkingDirectory $root
    if ($result.ExitCode -ne 0) {
        throw (New-ToolException -Message "Rebasing '$Branch' onto '$Parent' stopped on a conflict." -Hint 'Fix the files, then: git add <files> ; git rebase --continue ; sk sync   (or back out with: cf abort)' -Details @($result.Output | Select-Object -Last 6))
    }
    Invoke-GitMutation -Context $Context -Arguments @('config', "branch.$Branch.$STACK_BASE_KEY", $parentTip) -Operation 'Recording the new base' | Out-Null
    return $true
}

function Sync-Stack {
    param([Parameter(Mandatory)]$Context)
    $root = $Context.Repository.Root
    $original = [string](Get-GitOutputOrNull -Arguments @('branch', '--show-current') -WorkingDirectory $root)
    $children = Get-StackMap -Root $root
    $queue = [System.Collections.Generic.Queue[string]]::new()
    foreach ($stackRoot in @($children.Keys | Where-Object { -not (Get-StackParent -Root $root -Branch $_) })) { $queue.Enqueue($stackRoot) }

    $rebased = 0
    while ($queue.Count -gt 0) {
        $parent = $queue.Dequeue()
        if (-not $children.ContainsKey($parent)) { continue }
        foreach ($child in $children[$parent]) {
            if (Sync-StackBranch -Context $Context -Parent $parent -Branch $child) { $rebased++ }
            $queue.Enqueue($child)
        }
    }
    if ($original -and -not $Context.Options.DryRun) {
        Invoke-GitMutation -Context $Context -Arguments @('switch', $original) -Operation "Returning to '$original'" | Out-Null
    }
    return "$rebased branch(es) rebased"
}

function Invoke-QuickStack {
    param([Parameter(Mandatory)]$Context)
    $values = @($Context.Options.Values)
    if ($values.Count -eq 0) {
        Show-Stack -Context $Context
        $Context.Report.Quiet = $true
        return
    }
    $stepName = 'Stacked branches'
    Enter-Step -Report $Context.Report -Name $stepName
    $detail = if ($values[0] -eq 'sync' -and $values.Count -eq 1) { Sync-Stack -Context $Context }
    else { New-StackedBranch -Context $Context -Name ($values -join '-') }
    Complete-Step -Context $Context -Name $stepName -Detail $detail
}

# --- the same verb in many repositories ----------------------------------------
function Get-ChildRepositories {
    param([Parameter(Mandatory)][string]$ParentPath)
    return @(Get-ChildItem -LiteralPath $ParentPath -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName '.git') } |
            Select-Object -First $MAX_MULTI_REPOSITORIES)
}

function Invoke-QuickMultiRepository {
    param([Parameter(Mandatory)]$Context)
    $values = @($Context.Options.Values)
    if ($values.Count -eq 0 -or $values[0] -notin $MULTI_REPOSITORY_VERBS) {
        throw (New-ToolException -Message 'mr runs one read-only verb in every repository under this folder.' -Hint "Usage: mr <verb>   with verb one of: $($MULTI_REPOSITORY_VERBS -join ', ')")
    }
    $repositories = @(Get-ChildRepositories -ParentPath (Get-Location).ProviderPath)
    if ($repositories.Count -eq 0) { throw (New-ToolException -Message 'No git repositories found directly under this folder.') }

    $arguments = @($values)
    if ($Context.Options.Account) { $arguments += @('--account', [string]$Context.Options.Account) }
    $shellPath = (Get-Process -Id $PID).Path
    $failed = [System.Collections.Generic.List[string]]::new()

    foreach ($repository in $repositories) {
        Write-Host ''
        Write-Host ("{0} {1}" -f $GLYPH_RULE, $repository.Name) -ForegroundColor Cyan
        Push-Location -LiteralPath $repository.FullName
        try {
            & $shellPath -NoProfile -File $script:ToolEntryPath @arguments
            if ($LASTEXITCODE -ne 0) { $failed.Add($repository.Name) }
        }
        finally { Pop-Location }
    }
    Write-Host ''
    if ($failed.Count -gt 0) {
        throw (New-ToolException -Message "$($failed.Count) of $($repositories.Count) repositories failed." -Details @($failed))
    }
    Write-LogSuccess "$($repositories.Count) repositories done."
}

# ---- module: 20-commit-and-pr-helpers.ps1 ----
# ----------------------------------------------------------------------------
# Smarter commit messages, pull request text editing, auto-merge without gh, merge guards
# ----------------------------------------------------------------------------
$GENERIC_DIRECTORY_NAMES = @('src', 'lib', 'app', 'apps', 'packages', 'source', 'sources', 'main', 'public', 'assets', 'js', 'css', 'scripts')

function ConvertFrom-PorcelainEntries {
    param([Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Lines)
    $entries = [System.Collections.Generic.List[object]]::new()
    foreach ($line in @($Lines | Where-Object { $_.Length -gt 3 })) {
        $status = $line.Substring(0, 2)
        $path = $line.Substring(3).Trim('"')
        if ($path -match ' -> (.+)$') { $path = $Matches[1].Trim('"') }
        $entries.Add([pscustomobject]@{ Status = $status; Path = ($path -replace '\\', '/') })
    }
    return @($entries)
}

function Get-CommonDirectoryName {
    param([Parameter(Mandatory)][string[]]$Paths)
    $directoryLists = @($Paths | ForEach-Object {
            $parts = @($_ -split '/')
            , @($parts | Select-Object -SkipLast 1)
        })
    if ($directoryLists.Count -eq 0) { return $null }

    $common = @($directoryLists[0])
    foreach ($directories in $directoryLists) {
        $length = 0
        while ($length -lt $common.Count -and $length -lt @($directories).Count -and $common[$length] -eq @($directories)[$length]) { $length++ }
        $common = @($common | Select-Object -First $length)
    }
    $meaningful = @($common | Where-Object { $_ -and $_ -notin $GENERIC_DIRECTORY_NAMES })
    if ($meaningful.Count -eq 0) { return $null }
    return [string]$meaningful[-1]
}

function Get-ChangeVerb {
    param([Parameter(Mandatory)][object[]]$Entries)
    $added = @($Entries | Where-Object { $_.Status -eq '??' -or $_.Status.Contains('A') }).Count
    $removed = @($Entries | Where-Object { $_.Status.Contains('D') }).Count
    if ($added -eq $Entries.Count) { return 'add' }
    if ($removed -eq $Entries.Count) { return 'remove' }
    return 'update'
}

function Get-SuggestedCommitMessage {
    param([Parameter(Mandatory)][object[]]$Entries)
    $verb = Get-ChangeVerb -Entries $Entries
    $paths = @($Entries | ForEach-Object { $_.Path })
    $directory = Get-CommonDirectoryName -Paths $paths
    $scope = if ($directory -and $directory.ToLowerInvariant() -match $COMMIT_SCOPE_PATTERN) { $directory.ToLowerInvariant() } else { $null }

    if ($Entries.Count -eq 1) {
        $stem = [System.IO.Path]::GetFileNameWithoutExtension($paths[0])
        if (-not $stem) { $stem = Split-Path -Leaf $paths[0] }
        return [pscustomobject]@{ Message = "$verb $stem"; Scope = $scope }
    }
    $subject = if ($directory) { "$verb $directory files" } else { "$verb $($Entries.Count) files" }
    return [pscustomobject]@{ Message = $subject; Scope = $scope }
}

# --- pull request text -----------------------------------------------------------
function Edit-PullRequestText {
    param(
        [Parameter(Mandatory)][string]$Title,
        [AllowEmptyString()][string]$Body = ''
    )
    if (-not (Test-CanPromptUser)) { return [pscustomobject]@{ Title = $Title; Body = $Body } }
    Write-Host ''
    Write-Host '  Pull request' -ForegroundColor Cyan
    Write-Host "  Title: $Title"
    $bodyPreview = (($Body -split "`r?`n") | Select-Object -First 4) -join "`n         "
    Write-Host "  Body:  $bodyPreview"
    $newTitle = Read-Host '  New title (Enter keeps it)'
    $newBody = Read-Host '  New body (Enter keeps it)'
    return [pscustomobject]@{
        Title = if ([string]::IsNullOrWhiteSpace($newTitle)) { $Title } else { $newTitle.Trim() }
        Body  = if ([string]::IsNullOrWhiteSpace($newBody)) { $Body } else { $newBody.Trim() }
    }
}

# --- auto-merge through GraphQL when the gh CLI is not installed --------------------
function Enable-AutoMergeWithApi {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][int]$PullRequestNumber,
        [Parameter(Mandatory)][string]$MergeMethod
    )
    $repository = $Context.Repository
    $pullRequest = Invoke-GitHubApi -Method 'Get' -Endpoint "repos/$($repository.Owner)/$($repository.Name)/pulls/$PullRequestNumber" -Token $Context.Token.Value -Operation 'Reading the pull request'
    $nodeId = [string](Get-OptionalProperty -InputObject $pullRequest -Name 'node_id')
    if (-not $nodeId) { throw (New-ToolException -Message 'GitHub did not return the pull request id.') }

    $query = 'mutation($id: ID!, $method: PullRequestMergeMethod!) { enablePullRequestAutoMerge(input: {pullRequestId: $id, mergeMethod: $method}) { pullRequest { number } } }'
    $body = @{ query = $query; variables = @{ id = $nodeId; method = $MergeMethod.ToUpperInvariant() } }
    $response = Invoke-GitHubMutation -Context $Context -Method 'Post' -Endpoint 'graphql' -Body $body -Operation 'Enabling auto-merge'
    $errors = if ($response) { Get-OptionalProperty -InputObject $response -Name 'errors' } else { $null }
    if ($errors) {
        $message = [string](@($errors | ForEach-Object { $_.message }) -join '; ')
        throw (New-ToolException -Message "GitHub refused auto-merge: $message" -Hint 'The repository needs auto-merge enabled in its settings and a branch protection rule with required checks.')
    }
}

# --- merge guards ---------------------------------------------------------------------
function Get-BlockingReviewers {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][int]$Number)
    $repository = $Context.Repository
    $reviews = @(Invoke-GitHubApi -Method 'Get' -Endpoint "repos/$($repository.Owner)/$($repository.Name)/pulls/$Number/reviews" -Token $Context.Token.Value -Operation 'Reading reviews')
    $latestByReviewer = @{}
    foreach ($review in $reviews) {
        $state = [string](Get-OptionalProperty -InputObject $review -Name 'state')
        if ($state -in @('COMMENTED', 'PENDING', '')) { continue }
        $user = Get-OptionalProperty -InputObject $review -Name 'user'
        $login = if ($user) { [string](Get-OptionalProperty -InputObject $user -Name 'login') } else { '' }
        if ($login) { $latestByReviewer[$login] = $state }
    }
    return @($latestByReviewer.Keys | Where-Object { $latestByReviewer[$_] -eq 'CHANGES_REQUESTED' })
}

function Confirm-PullRequestMergeable {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)]$PullRequest, [Parameter(Mandatory)][int]$Number)
    $mergeableState = [string](Get-OptionalProperty -InputObject $PullRequest -Name 'mergeable_state')
    if ($mergeableState -eq 'dirty') {
        throw (New-ToolException -Message "Pull request #$Number has merge conflicts." -Hint 'Update the branch (ub) or rebase (rb), fix the conflicts, push, and try again.')
    }
    $blockers = @(Get-BlockingReviewers -Context $Context -Number $Number)
    if ($blockers.Count -gt 0) {
        throw (New-ToolException -Message "Pull request #$Number has requested changes from: $($blockers -join ', ')." -Hint 'Address the review, ask for another look, then merge.')
    }
}

function Get-FirstValueLowercase {
    param([AllowNull()]$Values)
    $given = @($Values | Where-Object { $_ })
    if ($given.Count -eq 0) { return '' }
    return ([string]$given[0]).ToLowerInvariant()
}

# ---- module: 21-doctor-and-update.ps1 ----
# ----------------------------------------------------------------------------
# dr: health check of the tool and the current repository, up: look for a newer version
# ----------------------------------------------------------------------------
$MINIMUM_GIT_VERSION = [version]'2.25.0'
$UPDATE_VERSION_PATTERN = '\$TOOL_VERSION\s*=\s*''(?<version>\d+\.\d+\.\d+)'''

function New-DoctorResult {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][ValidateSet('ok', 'warn', 'fail')][string]$Status,
        [string]$Detail = ''
    )
    return [pscustomobject]@{ Name = $Name; Status = $Status; Detail = $Detail }
}

function Write-DoctorResult {
    param([Parameter(Mandatory)]$Result)
    $glyph = switch ($Result.Status) { 'ok' { $GLYPH_SUCCESS } 'warn' { $GLYPH_WARNING } default { $GLYPH_FAILURE } }
    $color = switch ($Result.Status) { 'ok' { 'Green' } 'warn' { 'Yellow' } default { 'Red' } }
    Write-Host ('  {0} {1,-20}' -f $glyph, $Result.Name) -ForegroundColor $color -NoNewline
    Write-Host $Result.Detail
}

function Test-DoctorPowerShell {
    $version = $PSVersionTable.PSVersion
    if ($version -lt [version]'5.1') { return (New-DoctorResult 'PowerShell' 'fail' "$version, needs 5.1 or newer") }
    return (New-DoctorResult 'PowerShell' 'ok' "$version")
}

function Test-DoctorGit {
    $output = Get-GitOutputOrNull -Arguments @('--version')
    if (-not $output) { return (New-DoctorResult 'Git' 'fail' 'git was not found on PATH') }
    if ($output -notmatch '(\d+\.\d+\.\d+)') { return (New-DoctorResult 'Git' 'warn' $output) }
    if ([version]$Matches[1] -lt $MINIMUM_GIT_VERSION) { return (New-DoctorResult 'Git' 'warn' "$($Matches[1]), $MINIMUM_GIT_VERSION or newer is recommended") }
    return (New-DoctorResult 'Git' 'ok' $Matches[1])
}

function Test-DoctorModules {
    $listed = Get-Variable -Name 'TOOL_MODULE_FILES' -Scope Script -ValueOnly -ErrorAction SilentlyContinue
    if ($listed) { return (New-DoctorResult 'Modules' 'ok' "$(@($listed).Count) loaded from the gh-tool folder") }
    return (New-DoctorResult 'Modules' 'ok' 'single-file bundle')
}

function Test-DoctorToolFolder {
    $directory = Get-ToolDirectory
    $probe = Join-Path $directory ".gh-tool-write-test-$PID"
    try {
        [System.IO.File]::WriteAllText($probe, 'ok')
        Remove-Item -LiteralPath $probe -Force
        return (New-DoctorResult 'Tool folder' 'ok' "writable ($directory)")
    }
    catch { return (New-DoctorResult 'Tool folder' 'warn' "not writable, settings and undo history cannot be saved ($directory)") }
}

function Test-DoctorAccounts {
    $config = Get-AccountsConfig
    if (-not $config -or $config.Accounts.Count -eq 0) {
        $legacy = [bool]($env:GITHUB_TOKEN -or $env:GH_TOKEN)
        if ($legacy) { return (New-DoctorResult 'Accounts' 'ok' 'no accounts file, using a token from the environment') }
        return (New-DoctorResult 'Accounts' 'warn' 'no account or token yet, local verbs still work (aa <id>, then at <id>)')
    }
    $withToken = @($config.Accounts | Where-Object { $_.token }).Count
    $default = if ($config.Default) { $config.Default } else { 'none' }
    $status = if ($withToken -eq 0) { 'warn' } else { 'ok' }
    return (New-DoctorResult 'Accounts' $status "$($config.Accounts.Count) account(s), $withToken with a PAT, active: $default")
}

function Test-DoctorTokenStorage {
    if (-not (Test-IsWindowsPlatform)) { return (New-DoctorResult 'Token storage' 'ok' 'encryption is Windows-only, skipped') }
    $path = Get-AccountsFilePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return (New-DoctorResult 'Token storage' 'ok' 'nothing stored') }
    $raw = [System.IO.File]::ReadAllText($path) | ConvertFrom-Json
    $accounts = @(Get-OptionalProperty -InputObject $raw -Name 'accounts' | Where-Object { $null -ne $_ })
    $plain = @($accounts | Where-Object { $_.token -and -not ([string]$_.token).StartsWith($TOKEN_ENCRYPTED_PREFIX) }).Count
    if ($plain -gt 0) { return (New-DoctorResult 'Token storage' 'warn' "$plain PAT(s) are stored as plain text, run: ae") }
    return (New-DoctorResult 'Token storage' 'ok' 'PATs are encrypted')
}

function Test-DoctorAccountsFileSafety {
    $directory = Get-ToolDirectory
    $inside = Get-GitOutputOrNull -Arguments @('rev-parse', '--is-inside-work-tree') -WorkingDirectory $directory
    if ($inside -eq 'true' -and (Test-Path -LiteralPath (Get-AccountsFilePath) -PathType Leaf)) {
        return (New-DoctorResult 'Accounts file' 'warn' 'it sits inside a git repository, so it could be committed by mistake. Move the tool out of the repo, or add gh-accounts.json to .gitignore')
    }
    return (New-DoctorResult 'Accounts file' 'ok' 'not inside a repository')
}

function Test-DoctorGitHubConnection {
    $config = Get-AccountsConfig
    $token = $null
    if ($config -and $config.Default) {
        $active = @($config.Accounts | Where-Object { $_.id -eq $config.Default } | Select-Object -First 1)
        if ($active.Count -gt 0) { $token = [string]$active[0].token }
    }
    if (-not $token) { $token = [string]$(if ($env:GITHUB_TOKEN) { $env:GITHUB_TOKEN } else { $env:GH_TOKEN }) }
    if (-not $token) { return (New-DoctorResult 'GitHub API' 'warn' 'skipped, no token available') }
    try {
        $user = Invoke-GitHubApi -Method 'Get' -Endpoint 'user' -Token $token -Operation 'Checking the token'
        return (New-DoctorResult 'GitHub API' 'ok' "reachable, authenticated as @$($user.login)")
    }
    catch { return (New-DoctorResult 'GitHub API' 'warn' "not usable: $($_.Exception.Message)") }
}

function Test-DoctorLauncher {
    if (Test-LauncherInstalled) { return (New-DoctorResult 'g launcher' 'ok' 'installed in your PowerShell profile') }
    return (New-DoctorResult 'g launcher' 'warn' 'not installed, run: ins')
}

function Test-DoctorExecutionPolicy {
    if (-not (Test-IsWindowsPlatform)) { return (New-DoctorResult 'Execution policy' 'ok' 'not applicable on this system') }
    $effective = [string](Get-ExecutionPolicy)
    if ($effective -in @('Restricted', 'AllSigned')) { return (New-DoctorResult 'Execution policy' 'warn' "$effective blocks local scripts. Run once: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned") }
    return (New-DoctorResult 'Execution policy' 'ok' $effective)
}

function Test-DoctorRepository {
    $root = Get-CurrentRepositoryRoot
    if (-not $root) { return @(New-DoctorResult 'Repository' 'ok' 'not inside a git repository, repository checks skipped') }

    $results = [System.Collections.Generic.List[object]]::new()
    $remote = Get-GitOutputOrNull -Arguments @('remote', 'get-url', $DEFAULT_REMOTE_NAME) -WorkingDirectory $root
    if (-not $remote) { $results.Add((New-DoctorResult 'Repository' 'warn' "$root has no '$DEFAULT_REMOTE_NAME' remote, GitHub verbs will not work")) }
    elseif ($remote -notmatch 'github\.com') { $results.Add((New-DoctorResult 'Repository' 'warn' "remote is not on github.com: $remote")) }
    else { $results.Add((New-DoctorResult 'Repository' 'ok' "$root")) }

    try {
        $config = Read-RepositoryConfig -Root $root
        $detail = if ($config) { "$REPOSITORY_CONFIG_FILE_NAME is valid" } else { "no $REPOSITORY_CONFIG_FILE_NAME (optional)" }
        $results.Add((New-DoctorResult 'Repo settings' 'ok' $detail))
    }
    catch { $results.Add((New-DoctorResult 'Repo settings' 'fail' $_.Exception.Message)) }

    $identity = Get-GitOutputOrNull -Arguments @('config', 'user.email') -WorkingDirectory $root
    if (-not $identity) { $results.Add((New-DoctorResult 'Git identity' 'warn' 'user.email is not set, commits will fail until you set it (git config user.email ...)')) }
    else { $results.Add((New-DoctorResult 'Git identity' 'ok' $identity)) }
    return @($results)
}

function Invoke-QuickDoctor {
    param([Parameter(Mandatory)]$Context)
    $checks = @(
        { Test-DoctorPowerShell }, { Test-DoctorGit }, { Test-DoctorModules }, { Test-DoctorToolFolder },
        { Test-DoctorExecutionPolicy }, { Test-DoctorAccounts }, { Test-DoctorTokenStorage },
        { Test-DoctorAccountsFileSafety }, { Test-DoctorGitHubConnection }, { Test-DoctorLauncher }, { Test-DoctorRepository }
    )
    Write-Host ''
    $failures = 0
    $warnings = 0
    foreach ($check in $checks) {
        foreach ($result in @(& $check)) {
            Write-DoctorResult -Result $result
            if ($result.Status -eq 'fail') { $failures++ }
            if ($result.Status -eq 'warn') { $warnings++ }
        }
    }
    Write-Host ''
    if ($failures -gt 0) {
        throw (New-ToolException -Message "$failures check(s) failed, $warnings warning(s)." -Hint 'Fix the red lines above first.')
    }
    $summary = if ($warnings -gt 0) { "No failures, $warnings warning(s)." } else { 'Everything looks good.' }
    Write-LogSuccess $summary
}

# --- update check --------------------------------------------------------------
function Test-IsAllowedUpdateUrl {
    param([Parameter(Mandatory)][string]$Url)
    return [bool]($Url -match '^https://' -or $Url -match '^http://(127\.0\.0\.1|localhost)(:\d+)?/')
}

function Get-UpdateVersionContent {
    param([AllowEmptyString()][string]$Url = '')
    $override = [string]$env:GH_TOOL_UPDATE_FILE
    if ($override) {
        if (-not (Test-Path -LiteralPath $override -PathType Leaf)) {
            throw (New-ToolException -Message "GH_TOOL_UPDATE_FILE points at a missing file: $override" -Hint 'This environment variable is a testing seam; unset it for normal update checks.')
        }
        return [System.IO.File]::ReadAllText($override)
    }
    try {
        $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -ErrorAction Stop -TimeoutSec $GITHUB_API_TIMEOUT_SECONDS
    }
    catch { throw (New-ToolException -Message "Could not reach $Url" -Hint 'Check your connection and the address.' -Details @($_.Exception.Message)) }
    return [string]$response.Content
}

function Get-ToolUpdateArchiveSource {
    $override = [string]$env:GH_TOOL_UPDATE_ZIP_URL
    if ($override) {
        if ($override -match '^https://' -or $override -match '^http://(127\.0\.0\.1|localhost)(:\d+)?/' -or (Test-Path -LiteralPath $override -PathType Leaf)) {
            return $override
        }
        throw (New-ToolException -Message 'GH_TOOL_UPDATE_ZIP_URL must be https://, localhost http://, or an existing file.' -Hint 'This environment variable is a testing seam; unset it for normal updates.')
    }
    return $TOOL_REPO_ZIP_URL
}

function Expand-ToolUpdateArchive {
    param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Destination)
    $archivePath = Join-Path $Destination 'gh-tool-update.zip'
    if (Test-Path -LiteralPath $Source -PathType Leaf) {
        Copy-Item -LiteralPath $Source -Destination $archivePath -Force
    }
    else {
        try {
            Invoke-WebRequest -Uri $Source -OutFile $archivePath -UseBasicParsing -ErrorAction Stop -TimeoutSec $GITHUB_API_TIMEOUT_SECONDS
        }
        catch {
            throw (New-ToolException -Message "Could not download the update from $Source" -Hint 'Check the network connection and try again.' -Details @($_.Exception.Message))
        }
    }

    $extractRoot = Join-Path $Destination 'extracted'
    Expand-Archive -LiteralPath $archivePath -DestinationPath $extractRoot -Force
    $candidates = @((Get-Item -LiteralPath $extractRoot)) + @(Get-ChildItem -LiteralPath $extractRoot -Directory)
    foreach ($candidate in $candidates) {
        $entryPath = Join-Path $candidate.FullName 'gh-tool.ps1'
        $moduleDirectory = Join-Path $candidate.FullName 'gh-tool'
        if ((Test-Path -LiteralPath $entryPath -PathType Leaf) -and (Test-Path -LiteralPath $moduleDirectory -PathType Container)) {
            return $candidate.FullName
        }
    }
    throw (New-ToolException -Message 'The downloaded archive does not look like a gh-tool release.' -Hint 'It must contain gh-tool.ps1 and the gh-tool folder.')
}

function Get-ToolVersionFromFolder {
    param([Parameter(Mandatory)][string]$Folder)
    $candidates = @(
        (Join-Path (Join-Path $Folder 'gh-tool') '01-constants.ps1'),
        (Join-Path $Folder 'gh-tool.ps1')
    )
    foreach ($path in $candidates) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        $text = [System.IO.File]::ReadAllText($path)
        if ($text -match $UPDATE_VERSION_PATTERN) { return [version]$Matches['version'] }
    }
    return $null
}

function Copy-ToolUpdateDirectory {
    param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Destination)
    if (-not (Test-Path -LiteralPath $Destination -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $Destination -Force
    }
    foreach ($item in @(Get-ChildItem -LiteralPath $Source -Force)) {
        if ($item.Name -eq '.git') { continue }
        $target = Join-Path $Destination $item.Name
        if ($item.PSIsContainer) {
            Copy-ToolUpdateDirectory -Source $item.FullName -Destination $target
        }
        else {
            if ($TOOL_DATA_FILE_NAMES -contains $item.Name) { continue }
            Copy-Item -LiteralPath $item.FullName -Destination $target -Force
        }
    }
}

function Copy-ToolUpdateFiles {
    param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Destination)
    foreach ($item in @(Get-ChildItem -LiteralPath $Source -Force)) {
        if ($item.Name -eq '.git') { continue }
        $target = Join-Path $Destination $item.Name
        if ($item.PSIsContainer) {
            Copy-ToolUpdateDirectory -Source $item.FullName -Destination $target
        }
        else {
            if ($TOOL_DATA_FILE_NAMES -contains $item.Name) { continue }
            Copy-Item -LiteralPath $item.FullName -Destination $target -Force
        }
    }
}

function Update-ToolFiles {
    param([Parameter(Mandatory)][version]$LatestVersion)
    $toolDirectory = Get-ToolDirectory
    $source = Get-ToolUpdateArchiveSource
    $dataFiles = @($TOOL_DATA_FILE_NAMES | Where-Object { Test-Path -LiteralPath (Join-Path $toolDirectory $_) -PathType Leaf })

    $tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('gh-tool-update-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    $null = New-Item -ItemType Directory -Path $tempRoot -Force
    try {
        $extractedRoot = Expand-ToolUpdateArchive -Source $source -Destination $tempRoot
        $downloadedVersion = Get-ToolVersionFromFolder -Folder $extractedRoot
        if ($null -eq $downloadedVersion) {
            throw (New-ToolException -Message 'The downloaded archive does not declare a gh-tool version.' -Hint 'It must contain gh-tool\01-constants.ps1 or gh-tool.ps1 with $TOOL_VERSION.')
        }
        if ($downloadedVersion -lt $LatestVersion) {
            throw (New-ToolException -Message "The downloaded archive is version $downloadedVersion, older than $LatestVersion." -Hint 'Try again later, or download the release manually.')
        }

        Copy-ToolUpdateFiles -Source $extractedRoot -Destination $toolDirectory

        $skillPath = Join-Path $toolDirectory $SKILL_FILE_NAME
        $skillNote = 'no SKILL.md'
        if (Test-Path -LiteralPath $skillPath -PathType Leaf) {
            $original = [System.IO.File]::ReadAllText($skillPath)
            $patched = Update-SkillContentPaths -Content $original -ScriptPath ([string]$script:ToolEntryPath) -RootPath $toolDirectory
            if ($patched -ne $original) { Write-SkillFile -Path $skillPath -Content $patched }
            if (-not $patched.Contains([string]$script:ToolEntryPath)) {
                Write-LogWarning "$SKILL_FILE_NAME does not mention $($script:ToolEntryPath); check its path references."
            }
            $refreshed = @(Update-InstalledSkillCopies -SkillPath $skillPath)
            $skillNote = if ($refreshed.Count -gt 0) { "SKILL.md updated, $($refreshed.Count) agent copy(ies) refreshed" } else { 'SKILL.md updated' }
        }

        $kept = if ($dataFiles.Count -gt 0) { "kept $($dataFiles -join ', ')" } else { 'no data files present' }
        return "updated $TOOL_VERSION -> $downloadedVersion; $kept; $skillNote"
    }
    finally {
        if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

function Invoke-ToolSelfUpdate {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][version]$LatestVersion,
        [Parameter(Mandatory)][string]$StepName
    )
    $toolDirectory = Get-ToolDirectory
    $source = Get-ToolUpdateArchiveSource
    $dataFiles = @($TOOL_DATA_FILE_NAMES | Where-Object { Test-Path -LiteralPath (Join-Path $toolDirectory $_) -PathType Leaf })

    if ($Context.Options.DryRun) {
        Write-LogDryRun "download $source and replace the tool files in $toolDirectory"
        $keepNote = if ($dataFiles.Count -gt 0) { $dataFiles -join ', ' } else { 'no data files present' }
        Write-LogDryRun "keep data files: $keepNote"
        Complete-Step -Context $Context -Name $StepName -Detail "would update $TOOL_VERSION -> $LatestVersion"
        return
    }

    $detail = Update-ToolFiles -LatestVersion $LatestVersion
    Complete-Step -Context $Context -Name $StepName -Detail $detail
    Write-LogInfo 'The new version takes effect on the next run.'
}

function Invoke-QuickUpdate {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Check for updates'
    Enter-Step -Report $Context.Report -Name $stepName

    $url = [string](@($Context.Options.Values) | Select-Object -First 1)
    if (-not $url) { $url = Get-ToolSetting -Name 'updateUrl' }
    $overrideFile = [string]$env:GH_TOOL_UPDATE_FILE
    if (-not $overrideFile) {
        if (-not $url) {
            throw (New-ToolException -Message 'No update address is set.' -Hint 'Point it at the raw text of 01-constants.ps1 (or the bundled gh-tool.ps1): cfg updateUrl https://...')
        }
        if (-not (Test-IsAllowedUpdateUrl -Url $url)) {
            throw (New-ToolException -Message 'The update address must start with https://' -Hint 'Local test servers on 127.0.0.1 are also allowed.')
        }
    }

    $content = Get-UpdateVersionContent -Url $url
    if ($content -notmatch $UPDATE_VERSION_PATTERN) {
        throw (New-ToolException -Message 'That address does not contain a gh-tool version.' -Hint 'It must point at a file that defines $TOOL_VERSION.')
    }
    $latest = [version]$Matches['version']
    $current = [version]$TOOL_VERSION
    if ($latest -gt $current) {
        $apply = [bool](Get-OptionalProperty -InputObject $Context.Options -Name 'Apply')
        if (-not $apply) {
            Write-LogWarning "Version $latest is available (you have $current)."
            Write-LogInfo 'Run "up --apply" to download and replace the tool files. Accounts, settings and undo history are kept.'
            Complete-Step -Context $Context -Name $stepName -Detail "update available: $latest"
            return
        }
        Invoke-ToolSelfUpdate -Context $Context -LatestVersion $latest -StepName $stepName
        return
    }
    Complete-Step -Context $Context -Name $stepName -Detail "up to date ($current)"
}

function Request-UpdateCheck {
    param([string]$PlannedAction = '')
    if ($env:GH_TOOL_NO_UPDATE_CHECK -eq '1') { return }
    if ($PlannedAction -eq 'update') { return }
    if (-not (Test-CanPromptUser)) { return }

    $url = Get-ToolSetting -Name 'updateUrl'
    if (-not $url -or -not (Test-IsAllowedUpdateUrl -Url $url)) { return }

    $state = Read-ToolState
    $lastCheck = [string]$state.settings['lastUpdateCheck']
    if ($lastCheck) {
        try {
            $last = [datetime]::Parse($lastCheck, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind)
            # One automatic check per calendar day (local time). Explicit "up" ignores this.
            if ($last.ToLocalTime().Date -eq (Get-Date).Date) { return }
        }
        catch { }
    }
    $state.settings['lastUpdateCheck'] = (Get-Date).ToString('o')
    Save-ToolState -State $state

    try {
        Initialize-ProcessSettings
        $content = Get-UpdateVersionContent -Url $url
    }
    catch {
        Write-LogDebug "Update check skipped: $($_.Exception.Message)"
        return
    }
    if ($content -notmatch $UPDATE_VERSION_PATTERN) { return }
    $latest = [version]$Matches['version']
    $current = [version]$TOOL_VERSION
    if ($latest -le $current) { return }

    Write-Host ''
    Write-LogWarning "A newer version is available: $latest (you have $current)."
    $doUpdate = $true
    while ($true) {
        $answer = Read-Host 'Update now? [Y/n]'
        $text = ([string]$answer).Trim().ToLowerInvariant()
        if (-not $text -or $text -match '^(y|yes)$') { $doUpdate = $true; break }
        if ($text -match '^(n|no)$') { $doUpdate = $false; break }
        Write-Host '  Please answer y or n (press Enter for yes).' -ForegroundColor Yellow
    }
    if (-not $doUpdate) {
        Write-Host '  Skipped. Run "up --apply" whenever you want the update.' -ForegroundColor DarkGray
        return
    }
    try {
        $detail = Update-ToolFiles -LatestVersion $latest
        Write-LogSuccess "gh-tool $detail"
        Write-LogInfo 'The new version takes effect on the next run.'
    }
    catch {
        Write-LogWarning "Update failed: $($_.Exception.Message)"
        Write-LogInfo 'You can retry later with: up --apply'
    }
}

# ---- module: 22-register-extra-verbs.ps1 ----
# ----------------------------------------------------------------------------
# Verbs and quick actions added after the first release
# ----------------------------------------------------------------------------
Register-QuickAction -Name 'oops'   -Handler 'Invoke-QuickOops'           -Scope 'local'
Register-QuickAction -Name 'bump'   -Handler 'Invoke-QuickBump'           -Scope 'repo' -NeedsApi $true
Register-QuickAction -Name 'pick'   -Handler 'Invoke-QuickPick'           -Scope 'local'
Register-QuickAction -Name 'stack'  -Handler 'Invoke-QuickStack'          -Scope 'local'
Register-QuickAction -Name 'multi'  -Handler 'Invoke-QuickMultiRepository' -Scope 'none' -Quiet $true
Register-QuickAction -Name 'doctor' -Handler 'Invoke-QuickDoctor'         -Scope 'none' -Quiet $true
Register-QuickAction -Name 'update' -Handler 'Invoke-QuickUpdate'         -Scope 'none'
Register-QuickAction -Name 'skill'  -Handler 'Invoke-QuickSkill'          -Scope 'none'
Register-QuickAction -Name 'push'   -Handler 'Invoke-QuickPush'           -Scope 'repo'

Register-ShortcutEntry (New-ShortcutEntry 'oo' 'History' 'oo [list]' 'undo the last thing this tool did (commit, undo, delete, restore, rebase...); list shows the history' {
        param($Words)
        return (New-ActionParameters 'oops' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'bp' 'Ship and commit' 'bp [major|minor|patch]' 'bump the version: changelog, package.json, release commit, tag, GitHub release' {
        param($Words)
        return (New-ActionParameters 'bump' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'pk' 'Branches' 'pk [branches|stashes]' 'pick a branch or stash from a numbered list' {
        param($Words)
        return (New-ActionParameters 'pick' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'sk' 'Branches' 'sk [<name>|sync]' 'stacked branches: sk shows the stack, sk <name> adds one on top, sk sync rebases the chain' {
        param($Words)
        return (New-ActionParameters 'stack' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'mr' 'Look around' 'mr <verb>' 'run st, lo, bl, sy, pl, sc, df or sl in every repository under this folder' {
        param($Words)
        return (New-ActionParameters 'multi' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'dr' 'Tool' 'dr' 'health check: git, PowerShell, accounts, tokens, launcher, repository' {
        param($Words)
        return (New-ActionParameters 'doctor' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'up' 'Tool' 'up [url] [--apply]' 'look for a newer version; --apply downloads it and replaces the tool files' {
        param($Words)
        return (New-ActionParameters 'update' $Words)
    })
Register-ShortcutEntry (New-ShortcutEntry 'skill' 'Tool' 'skill [list|install|path] [target]' 'list, install, or locate the agent skill file (SKILL.md)' {
        param($Words)
        return (New-ActionParameters 'skill' $Words)
    })

# ---- module: 23-versioned-commit.ps1 ----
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

# ---- module: 24-skill.ps1 ----
# ----------------------------------------------------------------------------
# skill: list, install, and locate the agent skill file (SKILL.md)
# ----------------------------------------------------------------------------
function Get-SkillUserHome {
    $override = [string]$env:GH_TOOL_SKILL_HOME
    if ($override) { return $override }
    $userHome = [Environment]::GetFolderPath('UserProfile')
    if (-not $userHome) { $userHome = $HOME }
    return [string]$userHome
}

function Get-SkillSourcePath {
    return (Join-Path (Get-ToolDirectory) $SKILL_FILE_NAME)
}

function Join-SkillTargetPath {
    param([Parameter(Mandatory)][string]$UserHome, [Parameter(Mandatory)][string[]]$Parts)
    $path = $UserHome
    foreach ($part in $Parts) { $path = Join-Path $path $part }
    return $path
}

function Get-SkillTargets {
    $userHome = Get-SkillUserHome
    $targets = [System.Collections.Generic.List[object]]::new()
    foreach ($definition in $SKILL_TARGETS) {
        $path = Join-SkillTargetPath -UserHome $userHome -Parts $definition.Parts
        $parentDirectory = Join-SkillTargetPath -UserHome $userHome -Parts @($definition.Parts[0])
        $targets.Add([pscustomobject]@{
                Name      = $definition.Name
                Id        = $definition.Id
                Path      = $path
                Detected  = (Test-Path -LiteralPath $parentDirectory -PathType Container)
                Installed = (Test-Path -LiteralPath $path -PathType Leaf)
            })
    }
    return @($targets)
}

function Find-SkillTarget {
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Targets, [Parameter(Mandatory)][string]$Token)
    $needle = $Token.Trim().ToLowerInvariant()
    foreach ($target in $Targets) {
        if ($needle -eq $target.Id.ToLowerInvariant()) { return $target }
        if ($needle -eq $target.Name.ToLowerInvariant().Replace(' ', '')) { return $target }
    }
    $known = @($Targets | ForEach-Object { $_.Id }) -join ', '
    throw (New-ToolException -Message "Unknown agent skill target '$Token'." -Hint "Known targets: $known, or all.")
}

function Update-SkillContentPaths {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Content,
        [string]$ScriptPath = '',
        [string]$RootPath = ''
    )
    if (-not $ScriptPath) { $ScriptPath = [string]$script:ToolEntryPath }
    if (-not $RootPath) { $RootPath = Get-ToolDirectory }
    $escapedPlaceholderScript = $SKILL_PLACEHOLDER_SCRIPT_PATH.Replace('\', '\\')
    $escapedPlaceholderRoot = $SKILL_PLACEHOLDER_ROOT_PATH.Replace('\', '\\')
    $updated = $Content.Replace($SKILL_PLACEHOLDER_SCRIPT_PATH, $ScriptPath).Replace($SKILL_PLACEHOLDER_ROOT_PATH, $RootPath)
    return $updated.Replace($escapedPlaceholderScript, $ScriptPath.Replace('\', '\\')).Replace($escapedPlaceholderRoot, $RootPath.Replace('\', '\\'))
}

function Write-SkillFile {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][AllowEmptyString()][string]$Content)
    $directory = Split-Path -Parent $Path
    if ($directory -and -not (Test-Path -LiteralPath $directory -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $directory -Force
    }
    [System.IO.File]::WriteAllText($Path, $Content, [System.Text.UTF8Encoding]::new($false))
}

function Update-InstalledSkillCopies {
    param([Parameter(Mandatory)][string]$SkillPath)
    $updated = [System.Collections.Generic.List[string]]::new()
    if (-not (Test-Path -LiteralPath $SkillPath -PathType Leaf)) { return @() }
    $content = [System.IO.File]::ReadAllText($SkillPath)
    foreach ($target in @(Get-SkillTargets)) {
        if (-not $target.Installed) { continue }
        $existing = [System.IO.File]::ReadAllText($target.Path)
        if ($existing -ne $content) {
            [System.IO.File]::WriteAllText($target.Path, $content, [System.Text.UTF8Encoding]::new($false))
            $updated.Add($target.Path)
        }
    }
    return @($updated)
}

function Show-SkillList {
    param([Parameter(Mandatory)]$Context)
    $sourcePath = Get-SkillSourcePath
    $sourceState = if (Test-Path -LiteralPath $sourcePath -PathType Leaf) { 'found' } else { 'missing' }
    Write-Host ''
    Write-Host '  Agent skill targets' -ForegroundColor Cyan
    Write-Host ("  Source       {0} ({1})" -f $sourcePath, $sourceState)
    foreach ($target in @(Get-SkillTargets)) {
        $state = if ($target.Installed) { 'installed' } else { 'not installed' }
        $detected = if ($target.Detected) { 'detected' } else { 'no folder yet' }
        Write-Host ('  {0,-12} {1,-14} {2}  ({3})' -f $target.Name, $state, $target.Path, $detected)
    }
    Write-Host ''
    Write-Host '  Install with: skill install <opencode|claude|codex|all>' -ForegroundColor DarkGray
    $Context.Report.Quiet = $true
}

function Show-SkillPath {
    param([Parameter(Mandatory)]$Context, [AllowEmptyCollection()][string[]]$Targets = @())
    $Context.Report.Quiet = $true
    if ($Targets.Count -eq 0) {
        Write-Host (Get-SkillSourcePath)
        return
    }
    $allTargets = @(Get-SkillTargets)
    $target = Find-SkillTarget -Targets $allTargets -Token $Targets[0]
    Write-Host $target.Path
}

function Install-Skill {
    param([Parameter(Mandatory)]$Context, [AllowEmptyCollection()][string[]]$Requested = @())
    $stepName = 'Install agent skill'
    Enter-Step -Report $Context.Report -Name $stepName

    $sourcePath = Get-SkillSourcePath
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw (New-ToolException -Message "$SKILL_FILE_NAME was not found in $(Get-ToolDirectory)." -Hint 'Keep SKILL.md next to gh-tool.ps1.')
    }

    $allTargets = @(Get-SkillTargets)
    $selected = [System.Collections.Generic.List[object]]::new()
    if ($Requested.Count -eq 0) {
        foreach ($target in $allTargets) {
            if ($target.Detected -or $target.Installed) { $selected.Add($target) }
        }
        if ($selected.Count -eq 0) {
            $known = @($allTargets | ForEach-Object { $_.Id }) -join ', '
            throw (New-ToolException -Message 'No agent skill folder was detected on this machine.' -Hint "Name a target to create one: skill install $known")
        }
    }
    else {
        foreach ($token in $Requested) {
            if ($token.Trim().ToLowerInvariant() -eq 'all') {
                foreach ($target in $allTargets) { if (-not $selected.Contains($target)) { $selected.Add($target) } }
                continue
            }
            $target = Find-SkillTarget -Targets $allTargets -Token $token
            if (-not $selected.Contains($target)) { $selected.Add($target) }
        }
    }

    $content = Update-SkillContentPaths -Content ([System.IO.File]::ReadAllText($sourcePath))
    if (-not $content.Contains([string]$script:ToolEntryPath)) {
        Write-LogWarning "$SKILL_FILE_NAME does not mention $($script:ToolEntryPath); its path references may be stale."
    }

    if ($Context.Options.DryRun) {
        foreach ($target in $selected) { Write-LogDryRun "write $($target.Path)" }
        Complete-Step -Context $Context -Name $stepName -Detail "would install for $(@($selected | ForEach-Object { $_.Name }) -join ', ')"
        return
    }

    $results = [System.Collections.Generic.List[string]]::new()
    foreach ($target in $selected) {
        $changed = $true
        if ($target.Installed) {
            $existing = [System.IO.File]::ReadAllText($target.Path)
            if ($existing -eq $content) { $changed = $false }
        }
        if ($changed) { Write-SkillFile -Path $target.Path -Content $content }
        $state = if ($changed) { 'installed' } else { 'up to date' }
        $results.Add("$($target.Name) ($state)")
        Write-LogInfo "$($target.Name): $($target.Path) [$state]"
    }
    Complete-Step -Context $Context -Name $stepName -Detail ($results -join '; ')
}

function Invoke-QuickSkill {
    param([Parameter(Mandatory)]$Context)
    $values = @($Context.Options.Values)
    $subcommand = if ($values.Count -gt 0) { ([string]$values[0]).ToLowerInvariant() } else { 'list' }
    $rest = @($values | Select-Object -Skip 1)
    switch ($subcommand) {
        'list' { Show-SkillList -Context $Context }
        'path' { Show-SkillPath -Context $Context -Targets ([string[]]$rest) }
        'install' { Install-Skill -Context $Context -Requested ([string[]]$rest) }
        default {
            throw (New-ToolException -Message "Unknown skill command '$subcommand'." -Hint 'Usage: skill [list|install|path] [opencode|claude|codex|all]')
        }
    }
}

# ---- module: 25-init-wizard.ps1 ----
# ----------------------------------------------------------------------------
# init wizard: friendly prompts for the "in" verb (new project on GitHub)
# ----------------------------------------------------------------------------
function Read-WizardText {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [AllowEmptyString()][string]$Default = ''
    )
    $label = if ($Default) { "$Prompt [$Default]" } else { $Prompt }
    $answer = Read-Host "  $label"
    if ($null -eq $answer) { return $Default }
    $text = ([string]$answer).Trim()
    if (-not $text) { return $Default }
    return $text
}

function Read-WizardConfirm {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [bool]$DefaultYes = $true
    )
    $suffix = if ($DefaultYes) { '[Y/n]' } else { '[y/N]' }
    while ($true) {
        $answer = ([string](Read-Host "  $Prompt $suffix")).Trim().ToLowerInvariant()
        if (-not $answer) { return $DefaultYes }
        if ($answer -match '^(y|yes)$') { return $true }
        if ($answer -match '^(n|no)$') { return $false }
        Write-Host '  Please answer y or n, or press Enter for the default.' -ForegroundColor Yellow
    }
}

function Read-WizardChoice {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [Parameter(Mandatory)][string[]]$Options,
        [int]$Default = 1
    )
    while ($true) {
        Write-Host "  $Prompt"
        for ($index = 0; $index -lt $Options.Count; $index++) {
            $marker = if (($index + 1) -eq $Default) { '*' } else { ' ' }
            Write-Host ("   {0} {1}) {2}" -f $marker, ($index + 1), $Options[$index])
        }
        $answer = ([string](Read-Host "  Number [$Default]")).Trim()
        if (-not $answer) { return $Default }
        $number = 0
        if ([int]::TryParse($answer, [ref]$number) -and $number -ge 1 -and $number -le $Options.Count) {
            return $number
        }
        Write-Host '  Enter one of the numbers shown.' -ForegroundColor Yellow
    }
}

function Read-WizardTemplates {
    $names = @($GITIGNORE_TEMPLATES.Keys | Where-Object { $_ -ne 'base' })
    Write-Host ("  .gitignore templates: base (always on), {0}" -f ($names -join ', '))
    while ($true) {
        $answer = ([string](Read-Host '  Templates (comma or space separated) [base]')).Trim()
        if (-not $answer) { return @('base') }
        $requested = @($answer -split '[,\s]+' | Where-Object { $_ })
        try {
            $selected = @(Get-IgnoreRulesForTemplates -Names $requested)
            return @('base') + @($selected | Where-Object { $_ -ne 'base' })
        }
        catch {
            Write-Host "  $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
}

function Invoke-InitWizard {
    param(
        [Parameter(Mandatory)][string]$DefaultName,
        [AllowEmptyString()][string]$DefaultDescription = '',
        [bool]$DefaultPublic = $false
    )
    Write-Host ''
    Write-Host '  New project setup' -ForegroundColor Cyan
    Write-Host '  Press Enter to accept a default.' -ForegroundColor DarkGray
    Write-Host ''

    $name = Read-WizardText -Prompt 'Repository name' -Default $DefaultName
    $description = Read-WizardText -Prompt 'Description (optional)' -Default $DefaultDescription
    $visibilityOptions = @('private', 'public')
    $defaultVisibility = if ($DefaultPublic) { 2 } else { 1 }
    $visibilityIndex = Read-WizardChoice -Prompt 'Visibility' -Options $visibilityOptions -Default $defaultVisibility
    $visibility = $visibilityOptions[$visibilityIndex - 1]
    $templates = Read-WizardTemplates

    Write-Host ''
    Write-Host '  Summary' -ForegroundColor Cyan
    Write-Host ("    Name         {0}" -f $name)
    Write-Host ("    Visibility   {0}" -f $visibility)
    if ($description) { Write-Host ("    Description  {0}" -f $description) }
    Write-Host ("    Ignore       {0}" -f ($templates -join ', '))
    Write-Host ''
    if (-not (Read-WizardConfirm -Prompt 'Create this project?' -DefaultYes $true)) { return $null }

    return [pscustomobject]@{
        Name        = $name
        Description = $description
        Visibility  = $visibility
        Templates   = [string[]]@($templates)
    }
}

# ---- module: 26-accounts-backup.ps1 ----
# ----------------------------------------------------------------------------
# ab: password-encrypted backup and restore of gh-accounts.json
# ----------------------------------------------------------------------------
# The backup is a JSON envelope holding AES-256-CBC ciphertext. The key comes from
# PBKDF2 (Rfc2898DeriveBytes) over the password and a random salt. Tokens that are
# readable on this machine are stored inside the encrypted payload as plain text so
# the backup can be restored on another machine; Save-AccountsConfig re-protects them
# with the local platform encryption on restore.

function Resolve-AccountBackupPath {
    param([AllowEmptyString()][string]$Path = '')
    if (-not $Path) { return (Join-Path (Get-ToolDirectory) $ACCOUNTS_BACKUP_FILE_NAME) }
    $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    if (Test-Path -LiteralPath $resolved -PathType Container) {
        return (Join-Path $resolved $ACCOUNTS_BACKUP_FILE_NAME)
    }
    return $resolved
}

function ConvertFrom-BackupSecureString {
    param([Parameter(Mandatory)][System.Security.SecureString]$Secure)
    $pointer = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
    try { return [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer) }
    finally { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
}

function Read-AccountBackupPassword {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [switch]$Confirm
    )
    $override = [string]$env:GH_TOOL_BACKUP_PASSWORD
    if ($override) {
        if ($override.Length -lt 8) {
            throw (New-ToolException -Message 'The backup password must be at least 8 characters.' -Hint 'This environment variable is a testing seam; unset it for normal use.')
        }
        return $override
    }
    if (-not (Test-CanPromptUser)) {
        throw (New-ToolException -Message 'A backup password is needed.' -Hint 'Run this in an interactive terminal. Automation can set GH_TOOL_BACKUP_PASSWORD.')
    }
    $plain = ''
    try {
        $secure = Read-Host -Prompt "  $Prompt" -AsSecureString
        if ($null -ne $secure -and $secure.Length -gt 0) { $plain = ConvertFrom-BackupSecureString -Secure $secure }
    }
    catch {
        throw (New-ToolException -Message 'The backup password could not be read from this terminal.' -Details @($_.Exception.Message))
    }
    if ($plain.Length -lt 8) {
        throw (New-ToolException -Message 'The backup password must be at least 8 characters.' -Hint 'Use a longer password; it protects every token in the backup.')
    }
    if ($Confirm) {
        $again = ''
        try {
            $second = Read-Host -Prompt '  Repeat the password' -AsSecureString
            if ($null -ne $second -and $second.Length -gt 0) { $again = ConvertFrom-BackupSecureString -Secure $second }
        }
        catch {
            throw (New-ToolException -Message 'The backup password could not be read from this terminal.' -Details @($_.Exception.Message))
        }
        if ($again -ne $plain) {
            throw (New-ToolException -Message 'The passwords did not match. Nothing was written.')
        }
    }
    return $plain
}

function Get-AccountBackupKey {
    param(
        [Parameter(Mandatory)][string]$Password,
        [Parameter(Mandatory)][byte[]]$Salt,
        [Parameter(Mandatory)][int]$Iterations
    )
    $derive = New-Object System.Security.Cryptography.Rfc2898DeriveBytes($Password, $Salt, $Iterations)
    try { return $derive.GetBytes(32) }
    finally { $derive.Dispose() }
}

function Protect-AccountBackupText {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$PlainText,
        [Parameter(Mandatory)][string]$Password
    )
    $salt = New-Object byte[] 16
    $iv = New-Object byte[] 16
    $random = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $random.GetBytes($salt)
        $random.GetBytes($iv)
    }
    finally { $random.Dispose() }

    $key = Get-AccountBackupKey -Password $Password -Salt $salt -Iterations $ACCOUNTS_BACKUP_ITERATIONS
    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.KeySize = 256
        $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC
        $aes.Padding = [System.Security.Cryptography.PaddingMode]::PKCS7
        $aes.Key = $key
        $aes.IV = $iv
        $encryptor = $aes.CreateEncryptor()
        try {
            $plainBytes = [System.Text.Encoding]::UTF8.GetBytes($PlainText)
            $cipherBytes = $encryptor.TransformFinalBlock($plainBytes, 0, $plainBytes.Length)
        }
        finally { $encryptor.Dispose() }
    }
    finally { $aes.Dispose() }

    return [pscustomobject]@{
        Iterations = $ACCOUNTS_BACKUP_ITERATIONS
        Salt       = [Convert]::ToBase64String($salt)
        Iv         = [Convert]::ToBase64String($iv)
        Ciphertext = [Convert]::ToBase64String($cipherBytes)
    }
}

function Unprotect-AccountBackupText {
    param(
        [Parameter(Mandatory)]$Envelope,
        [Parameter(Mandatory)][string]$Password
    )
    try {
        $iterations = [int](Get-OptionalProperty -InputObject $Envelope -Name 'iterations')
        $salt = [Convert]::FromBase64String([string](Get-OptionalProperty -InputObject $Envelope -Name 'salt'))
        $iv = [Convert]::FromBase64String([string](Get-OptionalProperty -InputObject $Envelope -Name 'iv'))
        $cipherBytes = [Convert]::FromBase64String([string](Get-OptionalProperty -InputObject $Envelope -Name 'ciphertext'))
    }
    catch {
        throw (New-ToolException -Message 'The backup file is missing its encryption fields.' -Hint 'Point ab restore at a file created by ab.')
    }
    if ($iterations -lt 1000 -or $salt.Length -lt 8 -or $iv.Length -ne 16 -or $cipherBytes.Length -eq 0) {
        throw (New-ToolException -Message 'The backup file has invalid encryption fields.' -Hint 'Point ab restore at a file created by ab.')
    }

    $key = Get-AccountBackupKey -Password $Password -Salt $salt -Iterations $iterations
    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.KeySize = 256
        $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC
        $aes.Padding = [System.Security.Cryptography.PaddingMode]::PKCS7
        $aes.Key = $key
        $aes.IV = $iv
        $decryptor = $aes.CreateDecryptor()
        try {
            $plainBytes = $decryptor.TransformFinalBlock($cipherBytes, 0, $cipherBytes.Length)
            return [System.Text.Encoding]::UTF8.GetString($plainBytes)
        }
        finally { $decryptor.Dispose() }
    }
    catch {
        throw (New-ToolException -Message 'The backup could not be decrypted.' -Hint 'Check the password. The file may also be damaged.')
    }
    finally { $aes.Dispose() }
}

function ConvertTo-AccountBackupJson {
    param([Parameter(Mandatory)]$Config)
    $accounts = @($Config.Accounts | ForEach-Object {
            $token = [string]$_.token
            if (-not $token) {
                $stored = [string](Get-OptionalProperty -InputObject $_ -Name 'storedToken')
                if ($stored) {
                    Write-LogWarning "The PAT of '$($_.id)' is locked to this user or machine; it is kept as-is and can only be restored where it was created."
                    $token = $stored
                }
            }
            [ordered]@{
                id       = [string]$_.id
                login    = [string]$_.login
                token    = $token
                gitName  = [string]$_.gitName
                gitEmail = [string]$_.gitEmail
            }
        })
    $document = [ordered]@{
        version  = 1
        default  = [string]$Config.Default
        accounts = @($accounts)
    }
    return ($document | ConvertTo-Json -Depth 5)
}

function New-AccountBackup {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$StepName)
    $sourcePath = Get-AccountsFilePath
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw (New-ToolException -Message "There is no $ACCOUNTS_FILE_NAME yet." -Hint 'Add an account first with aa and at, or run ac.')
    }
    if ($Context.Options.DryRun) {
        Write-LogDryRun "encrypt $sourcePath into $Path with a password"
        Complete-Step -Context $Context -Name $StepName -Detail "would create an encrypted backup at $Path"
        return
    }

    $config = Get-AccountsConfig
    if (-not $config) {
        throw (New-ToolException -Message "There is no $ACCOUNTS_FILE_NAME yet." -Hint 'Add an account first with aa and at, or run ac.')
    }
    $password = Read-AccountBackupPassword -Prompt 'Backup password (8+ characters)' -Confirm
    $plainText = ConvertTo-AccountBackupJson -Config $config
    $protected = Protect-AccountBackupText -PlainText $plainText -Password $password
    $document = [ordered]@{
        format     = $ACCOUNTS_BACKUP_FORMAT
        version    = 1
        createdAt  = (Get-Date).ToUniversalTime().ToString('o')
        iterations = $protected.Iterations
        salt       = $protected.Salt
        iv         = $protected.Iv
        ciphertext = $protected.Ciphertext
    }
    $json = ($document | ConvertTo-Json -Depth 5) + [Environment]::NewLine
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $parent -Force
    }
    $tempPath = "$Path.tmp"
    [System.IO.File]::WriteAllText($tempPath, $json, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $tempPath -Destination $Path -Force
    Complete-Step -Context $Context -Name $StepName -Detail "encrypted backup of $(@($config.Accounts).Count) account(s) -> $Path"
    Write-LogInfo 'Keep the password separate from the backup. Do not commit the backup file.'
}

function Restore-AccountBackup {
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$StepName)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw (New-ToolException -Message "Backup file not found: $Path" -Hint 'Usage: ab restore [path]')
    }
    try {
        $envelope = [System.IO.File]::ReadAllText($Path) | ConvertFrom-Json
    }
    catch {
        throw (New-ToolException -Message "The backup file is not readable JSON: $Path" -Hint 'Point ab restore at a file created by ab.')
    }
    if ([string](Get-OptionalProperty -InputObject $envelope -Name 'format') -ne $ACCOUNTS_BACKUP_FORMAT) {
        throw (New-ToolException -Message 'That file is not a gh-tool account backup.' -Hint 'Point ab restore at a file created by ab.')
    }
    if ([int](Get-OptionalProperty -InputObject $envelope -Name 'version') -ne 1) {
        throw (New-ToolException -Message 'That backup uses an unsupported format version.' -Hint 'Update gh-tool and try again.')
    }

    $accountsPath = Get-AccountsFilePath
    if ($Context.Options.DryRun) {
        Write-LogDryRun "decrypt $Path and restore accounts into $accountsPath"
        Complete-Step -Context $Context -Name $StepName -Detail "would restore $Path into $accountsPath"
        return
    }
    if (Test-Path -LiteralPath $accountsPath -PathType Leaf) {
        Confirm-DestructiveAction -Options $Context.Options -Description "Replace the accounts in $accountsPath with the backup from $Path?"
    }

    $password = Read-AccountBackupPassword -Prompt 'Backup password'
    $plainText = Unprotect-AccountBackupText -Envelope $envelope -Password $password
    try {
        $parsed = $plainText | ConvertFrom-Json
    }
    catch {
        throw (New-ToolException -Message 'The decrypted backup is not valid JSON.' -Hint 'The backup file may be damaged.')
    }
    if ($null -eq $parsed) {
        throw (New-ToolException -Message 'The backup is empty.' -Hint 'The backup file may be damaged.')
    }

    $entries = @(Get-OptionalProperty -InputObject $parsed -Name 'accounts' | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-AccountEntry -Entry $_ })
    $defaultId = [string](Get-OptionalProperty -InputObject $parsed -Name 'default')
    if ($defaultId -and -not (@($entries | Where-Object { $_.id -eq $defaultId }).Count -gt 0)) {
        Write-LogWarning "The backup's active account '$defaultId' is not in the backup; no account will be active."
        $defaultId = ''
    }
    $restored = [pscustomobject]@{
        Path     = $accountsPath
        Default  = $defaultId
        Accounts = [object[]]$entries
    }
    $null = Save-AccountsConfig -Config $restored
    Complete-Step -Context $Context -Name $StepName -Detail "restored $($entries.Count) account(s) -> $accountsPath"
}

function Invoke-QuickAccountBackup {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Account backup'
    Enter-Step -Report $Context.Report -Name $stepName
    $values = @($Context.Options.Values | Where-Object { $_ })
    $subcommand = 'create'
    $pathArgument = ''
    if ($values.Count -gt 0) {
        $first = ([string]$values[0]).ToLowerInvariant()
        if ($first -eq 'restore') {
            $subcommand = 'restore'
            if ($values.Count -gt 1) { $pathArgument = [string]$values[1] }
        }
        elseif ($first -in @('create', 'backup')) {
            $subcommand = 'create'
            if ($values.Count -gt 1) { $pathArgument = [string]$values[1] }
        }
        else {
            $subcommand = 'create'
            $pathArgument = [string]$values[0]
        }
    }

    $path = Resolve-AccountBackupPath -Path $pathArgument
    if ($subcommand -eq 'restore') {
        Restore-AccountBackup -Context $Context -Path $path -StepName $stepName
    }
    else {
        New-AccountBackup -Context $Context -Path $path -StepName $stepName
    }
}

# ---- module: 27-hooks.ps1 ----
# ----------------------------------------------------------------------------
# hk: install, remove, or inspect the git pre-commit secret-scan hook
# ----------------------------------------------------------------------------
# The hook runs `gh-tool.ps1 sc` before every commit, so secrets are blocked even
# when someone commits with plain git instead of gh-tool. It is written in POSIX sh
# because Git for Windows runs hooks through its bundled shell.
$SECRET_HOOK_MARKER = '# gh-tool-secret-scan-hook'
$SECRET_HOOK_BACKUP_SUFFIX = '.before-gh-tool'

function ConvertTo-ShSingleQuoted {
    param([Parameter(Mandatory)][string]$Text)
    return "'" + $Text.Replace("'", "'\''") + "'"
}

function Get-RepositoryHooksDirectory {
    param([Parameter(Mandatory)]$Context)
    $root = $Context.Repository.Root
    $result = Invoke-GitCommand -Arguments @('rev-parse', '--git-path', 'hooks') -WorkingDirectory $root
    $value = [string](@($result.Output) | Select-Object -First 1)
    if (-not $value) {
        throw (New-ToolException -Message 'The git hooks folder could not be located.' -Hint 'Run this inside a git repository.')
    }
    if (-not [System.IO.Path]::IsPathRooted($value)) { $value = Join-Path $root $value }
    return [System.IO.Path]::GetFullPath($value)
}

function Get-SecretHookState {
    param([Parameter(Mandatory)][string]$HookPath)
    if (-not (Test-Path -LiteralPath $HookPath -PathType Leaf)) { return 'missing' }
    $text = [System.IO.File]::ReadAllText($HookPath)
    if ($text.Contains($SECRET_HOOK_MARKER)) { return 'managed' }
    return 'foreign'
}

function New-SecretHookScript {
    $toolPath = ([string]$script:ToolEntryPath) -replace '\\', '/'
    $lines = @(
        '#!/bin/sh',
        $SECRET_HOOK_MARKER,
        '# Installed by gh-tool (hk). Runs the secret scan on staged changes.',
        '# Remove with: gh-tool.ps1 hk remove',
        ('TOOL=' + (ConvertTo-ShSingleQuoted -Text $toolPath)),
        'if [ ! -f "$TOOL" ]; then exit 0; fi',
        'if command -v pwsh >/dev/null 2>&1; then',
        '  POWERSHELL=pwsh',
        'elif command -v powershell >/dev/null 2>&1; then',
        '  POWERSHELL=powershell',
        'else',
        '  echo "gh-tool secret scan skipped: PowerShell was not found" >&2',
        '  exit 0',
        'fi',
        'SHELL_ARGS="-NoProfile -File"',
        'case "$(uname -s 2>/dev/null)" in MINGW*|MSYS*|CYGWIN*) SHELL_ARGS="-NoProfile -ExecutionPolicy Bypass -File" ;; esac',
        'OUTPUT=$(GH_TOOL_NO_UPDATE_CHECK=1 GH_TOOL_NO_LAUNCHER_PROMPT=1 "$POWERSHELL" $SHELL_ARGS "$TOOL" sc 2>&1)',
        'STATUS=$?',
        'if [ "$STATUS" -ne 0 ]; then',
        '  printf "%s\n" "$OUTPUT" >&2',
        '  echo "Commit blocked by the gh-tool secret scan. Remove the secret, or bypass once with: git commit --no-verify" >&2',
        'fi',
        'exit "$STATUS"'
    )
    return (($lines -join "`n") + "`n")
}

function Invoke-QuickHooks {
    param([Parameter(Mandatory)]$Context)
    $stepName = 'Secret-scan hook'
    Enter-Step -Report $Context.Report -Name $stepName
    $values = @($Context.Options.Values | Where-Object { $_ })
    $subcommand = if ($values.Count -gt 0) { ([string]$values[0]).ToLowerInvariant() } else { 'status' }
    $hooksDirectory = Get-RepositoryHooksDirectory -Context $Context
    $hookPath = Join-Path $hooksDirectory 'pre-commit'
    $backupPath = $hookPath + $SECRET_HOOK_BACKUP_SUFFIX
    $state = Get-SecretHookState -HookPath $hookPath

    switch ($subcommand) {
        { $_ -in @('status', 'show', 'list') } {
            $stateText = switch ($state) {
                'managed' { 'installed (runs the secret scan before every commit)' }
                'foreign' { 'not installed by gh-tool (another pre-commit hook exists)' }
                default { 'not installed' }
            }
            Write-Host ''
            Write-Host '  Secret-scan pre-commit hook' -ForegroundColor Cyan
            Write-Host ("  Path    {0}" -f $hookPath)
            Write-Host ("  State   {0}" -f $stateText)
            Write-Host ''
            Write-Host '  Install with: hk install     Remove with: hk remove' -ForegroundColor DarkGray
            $Context.Report.Quiet = $true
        }
        'install' {
            if ($Context.Options.DryRun) {
                Write-LogDryRun "write $hookPath"
                if ($state -eq 'foreign') { Write-LogDryRun "back up the existing hook to $backupPath" }
                Complete-Step -Context $Context -Name $stepName -Detail 'would install the pre-commit secret-scan hook'
                return
            }
            if (-not (Test-Path -LiteralPath $hooksDirectory -PathType Container)) {
                $null = New-Item -ItemType Directory -Path $hooksDirectory -Force
            }
            if ($state -eq 'foreign') {
                if (-not $Context.Options.Yes) {
                    throw (New-ToolException -Message "A pre-commit hook already exists at $hookPath and was not installed by gh-tool." -Hint 'Run hk install --yes to back it up and replace it, or merge it by hand.')
                }
                Copy-Item -LiteralPath $hookPath -Destination $backupPath -Force
                Write-LogWarning "Existing pre-commit hook backed up to $backupPath"
            }
            $content = New-SecretHookScript
            [System.IO.File]::WriteAllText($hookPath, $content, [System.Text.UTF8Encoding]::new($false))
            if (Get-Command chmod -ErrorAction SilentlyContinue) {
                try { & chmod +x $hookPath 2>$null } catch { }
            }
            Complete-Step -Context $Context -Name $stepName -Detail "installed $hookPath"
            Write-LogInfo 'Commits now run the secret scan even outside gh-tool. Bypass once with: git commit --no-verify'
        }
        'remove' {
            if ($state -eq 'missing') {
                Complete-Step -Context $Context -Name $stepName -Detail 'no hook installed'
                return
            }
            if ($state -eq 'foreign') {
                throw (New-ToolException -Message "The pre-commit hook at $hookPath was not installed by gh-tool, so it was not removed." -Hint 'Delete or edit it by hand.')
            }
            if ($Context.Options.DryRun) {
                Write-LogDryRun "remove $hookPath"
                if (Test-Path -LiteralPath $backupPath -PathType Leaf) { Write-LogDryRun "restore $backupPath" }
                Complete-Step -Context $Context -Name $stepName -Detail 'would remove the pre-commit secret-scan hook'
                return
            }
            Remove-Item -LiteralPath $hookPath -Force
            if (Test-Path -LiteralPath $backupPath -PathType Leaf) {
                Move-Item -LiteralPath $backupPath -Destination $hookPath -Force
                Write-LogInfo "Restored the earlier pre-commit hook from $backupPath"
            }
            Complete-Step -Context $Context -Name $stepName -Detail "removed $hookPath"
        }
        default {
            throw (New-ToolException -Message "Unknown hooks command '$subcommand'." -Hint 'Usage: hk [status|install|remove]')
        }
    }
}

# ---- module: 28-worktrees.ps1 ----
# ----------------------------------------------------------------------------
# gw: git worktrees, stored beside the repository
# ----------------------------------------------------------------------------
# Default location for a branch worktree: <repo-parent>\<repo>-worktrees\<branch>
function ConvertTo-NormalizedPath {
    param([Parameter(Mandatory)][string]$Path)
    $full = [System.IO.Path]::GetFullPath($Path)
    return $full.TrimEnd('\', '/')
}

function Get-WorktreeEntries {
    param([Parameter(Mandatory)]$Context)
    $result = Invoke-GitCommand -Arguments @('worktree', 'list', '--porcelain') -WorkingDirectory $Context.Repository.Root
    Confirm-GitSucceeded -Result $result -Operation 'Listing worktrees'

    $entries = [System.Collections.Generic.List[object]]::new()
    $current = $null
    foreach ($line in @($result.Output)) {
        if ($line.StartsWith('worktree ')) {
            if ($current) { $entries.Add([pscustomobject]$current) }
            $current = [ordered]@{
                Path     = ConvertTo-NormalizedPath -Path $line.Substring(9)
                Branch   = ''
                Detached = $false
                Locked   = $false
                Prunable = $false
            }
        }
        elseif (-not $current) { continue }
        elseif ($line.StartsWith('branch ')) {
            $ref = $line.Substring(7)
            if ($ref.StartsWith('refs/heads/')) { $ref = $ref.Substring(11) }
            $current.Branch = $ref
        }
        elseif ($line -eq 'detached') { $current.Detached = $true }
        elseif ($line -eq 'locked' -or $line.StartsWith('locked ')) { $current.Locked = $true }
        elseif ($line -eq 'prunable' -or $line.StartsWith('prunable ')) { $current.Prunable = $true }
    }
    if ($current) { $entries.Add([pscustomobject]$current) }
    return @($entries)
}

function Get-DefaultWorktreePath {
    param(
        [Parameter(Mandatory)][object[]]$Entries,
        [Parameter(Mandatory)][string]$Branch
    )
    if ($Entries.Count -eq 0) {
        throw (New-ToolException -Message 'The main repository working tree could not be found.' -Hint 'Run this inside the repository.')
    }
    $mainRoot = $Entries[0].Path
    $parent = Split-Path -Parent $mainRoot
    $repoName = Split-Path -Leaf $mainRoot
    $base = Join-Path $parent "$repoName-worktrees"
    return (Join-Path $base $Branch)
}

function Find-WorktreeEntry {
    param(
        [Parameter(Mandatory)][object[]]$Entries,
        [Parameter(Mandatory)][string]$Target
    )
    $normalizedTarget = $null
    try { $normalizedTarget = ConvertTo-NormalizedPath -Path $Target } catch { $normalizedTarget = $null }
    foreach ($entry in $Entries) {
        if ($entry.Branch -and $entry.Branch -eq $Target) { return $entry }
        if ($normalizedTarget -and $entry.Path -eq $normalizedTarget) { return $entry }
    }
    return $null
}

function Invoke-WorktreeAdd {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$StepName,
        [Parameter(Mandatory)][string[]]$Words
    )
    $branch = [string](@($Words) | Select-Object -First 1)
    if (-not $branch) {
        throw (New-ToolException -Message 'gw add needs a branch name.' -Hint 'Usage: gw add <branch> [--from <ref>]')
    }
    $check = Invoke-GitCommand -Arguments @('check-ref-format', '--branch', $branch) -WorkingDirectory $Context.Repository.Root
    if ($check.ExitCode -ne 0) {
        throw (New-ToolException -Message "'$branch' is not a valid branch name." -Hint 'Use letters, digits, ., _, - and / (for example: feature/login).')
    }

    $entries = Get-WorktreeEntries -Context $Context
    $mainRoot = $entries[0].Path
    $path = Get-DefaultWorktreePath -Entries $entries -Branch $branch
    $existing = Find-WorktreeEntry -Entries $entries -Target $branch
    if ($existing) {
        throw (New-ToolException -Message "Branch '$branch' already has a worktree at $($existing.Path)." -Hint 'List worktrees with: gw')
    }
    if (Test-Path -LiteralPath $path) {
        throw (New-ToolException -Message "The worktree path already exists: $path" -Hint 'Remove or move that folder, or pick another branch name.')
    }

    $branchExists = Test-GitRefExists -Ref "refs/heads/$branch" -Root $mainRoot
    $arguments = @('worktree', 'add')
    if ($branchExists) {
        $arguments += @($path, $branch)
    }
    else {
        $startPoint = [string]$Context.Options.From
        if (-not $startPoint) { $startPoint = 'HEAD' }
        $arguments += @('-b', $branch, $path, $startPoint)
    }

    if (-not $Context.Options.DryRun) {
        $parent = Split-Path -Parent $path
        if ($parent -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
            $null = New-Item -ItemType Directory -Path $parent -Force
        }
    }
    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Adding worktree '$branch'" | Out-Null
    Complete-Step -Context $Context -Name $StepName -Detail "worktree for '$branch' -> $path"
    if (-not $Context.Options.DryRun) {
        Write-LogInfo "Open a terminal there with: cd `"$path`""
    }
}

function Invoke-WorktreeRemove {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$StepName,
        [Parameter(Mandatory)][string[]]$Words
    )
    $target = [string](@($Words) | Select-Object -First 1)
    if (-not $target) {
        throw (New-ToolException -Message 'gw remove needs a branch name or worktree path.' -Hint 'Usage: gw remove <branch|path> [--force]')
    }
    $entries = Get-WorktreeEntries -Context $Context
    $entry = Find-WorktreeEntry -Entries $entries -Target $target
    if (-not $entry) {
        throw (New-ToolException -Message "No worktree matches '$target'." -Hint 'List worktrees with: gw')
    }
    if ($entry.Path -eq $entries[0].Path) {
        throw (New-ToolException -Message 'The main working tree cannot be removed.' -Hint 'Remove a linked worktree instead.')
    }

    $dirty = $false
    $status = Invoke-GitCommand -Arguments @('status', '--porcelain') -WorkingDirectory $entry.Path
    if ($status.ExitCode -eq 0 -and @($status.Output).Count -gt 0) { $dirty = $true }
    if ($dirty -and -not $Context.Options.Force) {
        throw (New-ToolException -Message "The worktree at $($entry.Path) has uncommitted changes." -Hint 'Commit or stash them, or pass --force to discard them.')
    }
    if ($dirty) {
        Confirm-DestructiveAction -Options $Context.Options -Description "Force-removing the worktree at $($entry.Path) discards its uncommitted changes."
    }

    $arguments = @('worktree', 'remove')
    if ($Context.Options.Force) { $arguments += '--force' }
    $arguments += $entry.Path
    Invoke-GitMutation -Context $Context -Arguments $arguments -Operation "Removing worktree $($entry.Path)" | Out-Null
    $label = if ($entry.Branch) { $entry.Branch } else { $entry.Path }
    Complete-Step -Context $Context -Name $StepName -Detail "removed worktree '$label'"
}

function Invoke-QuickWorktree {
    param([Parameter(Mandatory)]$Context)
    $options = $Context.Options
    $values = @($options.Values | Where-Object { $_ })
    $subcommand = 'list'
    $rest = @()
    if ($values.Count -gt 0) {
        $first = ([string]$values[0]).ToLowerInvariant()
        if ($first -in @('list', 'ls')) { $subcommand = 'list'; $rest = @($values | Select-Object -Skip 1) }
        elseif ($first -in @('add', 'new')) { $subcommand = 'add'; $rest = @($values | Select-Object -Skip 1) }
        elseif ($first -in @('remove', 'rm')) { $subcommand = 'remove'; $rest = @($values | Select-Object -Skip 1) }
        elseif ($first -eq 'prune') { $subcommand = 'prune'; $rest = @($values | Select-Object -Skip 1) }
        else { $subcommand = 'add'; $rest = $values }
    }

    if ($subcommand -eq 'list') {
        $entries = Get-WorktreeEntries -Context $Context
        Write-Host ''
        foreach ($entry in $entries) {
            $branchLabel = if ($entry.Branch) { $entry.Branch } elseif ($entry.Detached) { '(detached)' } else { '(bare)' }
            $marker = if ($entry.Path -eq $entries[0].Path) { '*' } else { ' ' }
            $color = if ($entry.Path -eq $entries[0].Path) { 'Green' } else { 'Gray' }
            Write-Host ("  {0} {1,-24} {2}" -f $marker, $branchLabel, $entry.Path) -ForegroundColor $color
        }
        Write-Host ''
        $Context.Report.Quiet = $true
        return
    }

    $stepName = switch ($subcommand) {
        'add' { 'Add worktree' }
        'remove' { 'Remove worktree' }
        default { 'Prune worktrees' }
    }
    Enter-Step -Report $Context.Report -Name $stepName
    switch ($subcommand) {
        'add' { Invoke-WorktreeAdd -Context $Context -StepName $stepName -Words $rest }
        'remove' { Invoke-WorktreeRemove -Context $Context -StepName $stepName -Words $rest }
        'prune' {
            Invoke-GitMutation -Context $Context -Arguments @('worktree', 'prune') -Operation 'Pruning worktrees' | Out-Null
            Complete-Step -Context $Context -Name $stepName -Detail 'removed stale worktree records'
        }
    }
}

# ---- module: 29-platform.ps1 ----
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

$script:IsVerboseLoggingEnabled = $VerboseLog.IsPresent -or ($PSBoundParameters.ContainsKey('Verbose') -and $PSBoundParameters['Verbose'])

try {
    Invoke-Bootstrap -BoundParameters $PSBoundParameters -UnrecognizedTokens $RemainingArguments -IsBootstrapCompleted $BootstrapCompleted.IsPresent
}
catch {
    Write-ToolFailure -ErrorRecord $_
    exit 1
}

# Testing seam: dot-source the file with GH_TOOL_NO_MAIN=1 to load the functions without running anything.
if ($env:GH_TOOL_NO_MAIN -eq '1') { return }

# ----------------------------------------------------------------------------
# Entry point
# ----------------------------------------------------------------------------
$forwardableParameters = Select-ForwardableParameters -BoundParameters $PSBoundParameters
$isBareInvocation = ($forwardableParameters.Count -eq 0) -and (@($RemainingArguments).Count -eq 0)
if ($isBareInvocation) {
    Request-UpdateCheck
    Request-LauncherInstall
    Start-InteractiveShell
    exit 0
}

$toolOptions = [pscustomobject]@{
    Message    = $Message
    Amend      = $Amend.IsPresent
    Type       = $Type
    Scope      = $Scope
    All        = $All.IsPresent
    Path       = [string[]]@($Path | Where-Object { $_ })
    Force      = $Force.IsPresent
    Branch     = $Branch
    From       = $From
    Pr         = $Pr.IsPresent
    PrTitle    = $PrTitle
    PrBody     = $PrBody
    Draft      = $Draft.IsPresent
    AutoMerge  = $AutoMerge.IsPresent
    Issue      = $Issue.IsPresent
    IssueTitle = $IssueTitle
    IssueBody  = $IssueBody
    Tag        = $Tag
    Release    = $Release.IsPresent
    RepoCreate = $RepoCreate
    RepoDescription = $RepoDescription
    RepoPublic = $RepoPublic.IsPresent
    Status     = $Status.IsPresent
    Checkout   = $Checkout
    Switch     = $Switch
    Sync       = $Sync.IsPresent
    Log        = $Log.IsPresent
    Diff       = $Diff.IsPresent
    Show       = $Show
    CheckIgnore = $CheckIgnore
    Restore    = $Restore.IsPresent
    Grep       = $Grep
    Count      = $Count
    Staged     = $Staged.IsPresent
    Stat       = $Stat.IsPresent
    Between    = $Between
    PrStatus   = $PrStatus.IsPresent
    Watch      = $Watch.IsPresent
    Base       = $Base
    UpdateBranch = $UpdateBranch.IsPresent
    PrNumber   = $PrNumber
    Timeout    = $Timeout
    Account    = $Account
    Accounts   = $Accounts.IsPresent
    SetActive  = $SetActive
    TokenFor   = $TokenFor
    AddAccount = $AddAccount
    RemoveAccount = $RemoveAccount
    Rename     = $Rename
    Verify     = $Verify.IsPresent
    DryRun     = $DryRun.IsPresent
    Explain    = $Explain.IsPresent
    Recalc     = $Recalc.IsPresent
    Json       = $Json.IsPresent
    Compact    = $Compact.IsPresent
    CacheTtl   = $CacheTtl
    Ref        = $Ref
    Inputs     = [string[]]@($Inputs | Where-Object { $null -ne $_ })
    Method     = $Method
    Body       = $Body
    Org        = $Org
    Owner      = $Owner
    Color      = $Color
    Description = $Description
    Title      = $Title
    Notes      = $Notes
    Value      = $Value
    Checks     = $Checks.IsPresent
    Prerelease = $Prerelease.IsPresent
    DueOn      = $DueOn
    NewName    = $NewName
    Action     = $Action
    Values     = [string[]]@($Values | Where-Object { $null -ne $_ })
    Yes        = $Yes.IsPresent
    AllowSecrets = $AllowSecrets.IsPresent
    AutoBranch = $AutoBranch.IsPresent
    AutoType   = $AutoType.IsPresent
    AutoMessage = $AutoMessage.IsPresent
    NoPush     = $NoPush.IsPresent
    KeepBranch = $KeepBranch.IsPresent
    SkipChecks = $SkipChecks.IsPresent
    AllowLarge = $AllowLarge.IsPresent
    Apply      = $Apply.IsPresent
    Edit       = $Edit.IsPresent
    MergeMethod = $MergeMethod
}

$executionReport = New-ExecutionReport
if ($toolOptions.Json) { $script:GhStructuredOutput = 'json' }
elseif ($toolOptions.Compact) { $script:GhStructuredOutput = 'compact' }
if (-not $script:GhStructuredOutput) { Write-Host "$TOOL_NAME $TOOL_VERSION" -ForegroundColor DarkGray }
Request-UpdateCheck -PlannedAction $toolOptions.Action
if (-not $script:GhStructuredOutput) { Request-LauncherInstall -PlannedAction $toolOptions.Action }
try {
    Invoke-GitHubTool -Options $toolOptions -Report $executionReport
}
finally {
    # The account PAT was exported for git's credential helper; do not leave it in the
    # caller's session after the run.
    Restore-SessionEnvironment
}
exit $executionReport.ExitCode
