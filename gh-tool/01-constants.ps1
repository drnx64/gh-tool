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
