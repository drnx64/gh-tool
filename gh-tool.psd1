@{
    RootModule        = 'gh-tool.psm1'
    ModuleVersion     = '3.0.0'
    GUID              = 'a16f6b7c-4f0a-4e9b-9f7d-2b5c8d3e6a10'
    Author            = 'drnx64'
    CompanyName       = 'drnx64'
    Copyright         = '(c) drnx64. All rights reserved.'
    Description       = 'Safe GitHub CLI wrapper for PowerShell: workflow runs, checks, releases, labels, milestones, Projects v2, secrets/variables, search, raw API, dry-run, JSON/compact output, and versioned commits.'
    PowerShellVersion = '5.1'
    CompatiblePSEditions = @('Desktop', 'Core')
    FunctionsToExport = @('gh-tool')
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags         = @('github', 'cli', 'git', 'actions', 'workflow', 'automation', 'powershell')
            LicenseUri   = 'https://github.com/drnx64/gh-tool/blob/main/LICENSE'
            ProjectUri   = 'https://github.com/drnx64/gh-tool'
            ReleaseNotes = 'Adds first-class workflow run, checks, release, label, milestone, Projects v2, secrets/variables, search, and raw API verbs with --json, --compact, --dry-run, --yes, and --cache-ttl.'
        }
    }
}
