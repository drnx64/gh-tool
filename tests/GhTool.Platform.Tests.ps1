#Requires -Version 5.1
<#
.SYNOPSIS
    Pester tests for the platform verbs added in gh-tool 3.0.

.DESCRIPTION
    Loads the bundled script with GH_TOOL_NO_MAIN=1 and mocks the GitHub API
    functions, so every verb is exercised without network access.
#>

$ErrorActionPreference = 'Stop'
$env:GH_TOOL_NO_MAIN = '1'
$env:GH_TOOL_NO_UPDATE_CHECK = '1'


Describe 'gh-tool platform verbs' {
    BeforeAll {
        $testsFolder = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
        $toolPath = Join-Path (Split-Path -Parent $testsFolder) 'gh-tool.ps1'
        . $toolPath
        function New-TestContext {
            param(
                [string[]]$Values = @(),
                [hashtable]$Overrides = @{}
            )
            $options = [pscustomobject]@{
                Values = [string[]]$Values; DryRun = $false; Json = $false; Compact = $false
                Branch = ''; Ref = ''; Inputs = @(); Method = ''; Body = ''; Org = ''; Owner = ''
                Color = ''; Description = ''; Title = ''; Notes = ''; Value = ''; Checks = $false
                Prerelease = $false; DueOn = ''; NewName = ''; Force = $false; Watch = $false
                Timeout = 900; PrNumber = 0; PrStatus = $false; Base = ''; UpdateBranch = $false
                Draft = $false; Yes = $false; Pr = $false; Message = ''; All = $false; Path = @()
                Action = ''; Account = ''; CacheTtl = 0; Tag = ''; Release = $false
            }
            foreach ($key in $Overrides.Keys) { $options.$key = $Overrides[$key] }
            return [pscustomobject]@{
                Options = $options
                Report = New-ExecutionReport
                Repository = [pscustomobject]@{
                    Root = (Get-Location).ProviderPath; Owner = 'owner'; Name = 'repo'
                    RemoteName = 'origin'; RemoteUrl = 'https://github.com/owner/repo.git'
                    CurrentBranch = 'main'; DisplayBranch = 'main'; DefaultBranch = 'main'
                }
                Token = [pscustomobject]@{ Value = 'test-token'; Source = 'test'; Kind = 'legacy' }
                Account = $null
                TargetBranch = 'main'
            }
        }
    }
    BeforeEach {
        $script:GhStructuredOutput = 'json'
        $script:GhStructuredWarnings = [System.Collections.Generic.List[string]]::new()
        $script:GhStructuredDryRun = [System.Collections.Generic.List[string]]::new()
        $script:GhResult = $null
        Mock Invoke-GitHubApi { return $null }
        Mock Invoke-GitHubMutation { return $null }
    }

    Context 'workflow runs' {
        It 'run list maps workflow_runs' {
            Mock Invoke-GitHubApi {
                return [pscustomobject]@{ workflow_runs = @([pscustomobject]@{ id = 42; name = 'CI'; status = 'completed'; conclusion = 'success'; head_branch = 'main'; url = 'https://example/42' }) }
            }
            $context = New-TestContext -Values @('list')
            Invoke-PlatformRun -Context $context
            $script:GhResult.Verb | Should -Be 'run list'
            $script:GhResult.Data.count | Should -Be 1
            $script:GhResult.Data.runs[0].id | Should -Be 42
            Should -Invoke Invoke-GitHubApi -Times 1 -ParameterFilter { $Endpoint -like 'repos/owner/repo/actions/runs*' }
        }

        It 'run dispatch prints the exact dry-run call and builds inputs' {
            Mock Invoke-GitHubMutation { return $null }
            $context = New-TestContext -Values @('dispatch', 'ci.yml') -Overrides @{ Ref = 'main'; Inputs = @('environment=staging'); DryRun = $true }
            Invoke-PlatformRun -Context $context
            $script:GhResult.Data.dispatched | Should -BeFalse
            $script:GhResult.Data.inputs.environment | Should -Be 'staging'
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter {
                $Method -eq 'Post' -and $Endpoint -eq 'repos/owner/repo/actions/workflows/ci.yml/dispatches' -and $Body['inputs']['environment'] -eq 'staging'
            }
        }

        It 'run cancel posts to the cancel endpoint' {
            $context = New-TestContext -Values @('cancel', '42')
            Invoke-PlatformRun -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Post' -and $Endpoint -eq 'repos/owner/repo/actions/runs/42/cancel' }
        }

        It 'run rerun uses rerun-failed-jobs with --force' {
            $context = New-TestContext -Values @('rerun', '42') -Overrides @{ Force = $true }
            Invoke-PlatformRun -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Endpoint -eq 'repos/owner/repo/actions/runs/42/rerun-failed-jobs' }
        }

        It 'run logs dry-run plans the logs request' {
            $context = New-TestContext -Values @('logs', '42') -Overrides @{ DryRun = $true }
            Invoke-PlatformRun -Context $context
            $script:GhResult.Verb | Should -Be 'run logs'
            $script:GhResult.Data.runId | Should -Be '42'
        }
    }

    Context 'checks' {
        It 'checks commit reads check runs and statuses' {
            Mock Invoke-GitHubApi {
                if ($Endpoint -like '*/check-runs*') {
                    return [pscustomobject]@{ check_runs = @([pscustomobject]@{ name = 'build'; status = 'completed'; conclusion = 'success' }) }
                }
                return [pscustomobject]@{ statuses = @([pscustomobject]@{ context = 'legacy'; state = 'pending' }) }
            }
            $context = New-TestContext -Values @('abcdef1')
            Invoke-PlatformChecks -Context $context
            $script:GhResult.Data.total | Should -Be 2
            $script:GhResult.Data.passed | Should -Be 1
            $script:GhResult.Data.pending | Should -Be 1
        }

        It 'pr --checks dry-run does not call the API' {
            $context = New-TestContext -Overrides @{ Pr = $true; Checks = $true; DryRun = $true; PrNumber = 7 }
            Show-PullRequestChecks -Context $context
            $script:GhResult.Verb | Should -Be 'pr checks'
            Should -Invoke Invoke-GitHubApi -Times 0
        }
    }

    Context 'releases' {
        It 'release list maps releases' {
            Mock Invoke-GitHubApi {
                return @([pscustomobject]@{ id = 1; tag_name = 'v1.0.0'; name = 'v1'; draft = $false; prerelease = $false; html_url = 'https://example/release' })
            }
            $context = New-TestContext -Values @('list')
            Invoke-PlatformRelease -Context $context
            $script:GhResult.Data.count | Should -Be 1
            $script:GhResult.Data.releases[0].tag | Should -Be 'v1.0.0'
        }

        It 'release create is idempotent when the tag exists' {
            Mock Invoke-GitHubApi {
                return [pscustomobject]@{ id = 9; tag_name = 'v1.0.0'; name = 'v1'; draft = $false; prerelease = $false; html_url = 'https://example/release' }
            }
            $context = New-TestContext -Values @('create', 'v1.0.0')
            Invoke-PlatformRelease -Context $context
            $script:GhResult.Data.skipped | Should -BeTrue
            Should -Invoke Invoke-GitHubMutation -Times 0
        }

        It 'release delete uses --yes and the resolved release id' {
            Mock Invoke-GitHubApi { return [pscustomobject]@{ id = 9; tag_name = 'v1.0.0' } }
            $context = New-TestContext -Values @('delete', 'v1.0.0') -Overrides @{ Yes = $true }
            Invoke-PlatformRelease -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Delete' -and $Endpoint -eq 'repos/owner/repo/releases/9' }
        }
    }

    Context 'labels and milestones' {
        It 'labels create skips an existing label' {
            Mock Invoke-GitHubApi { return @([pscustomobject]@{ name = 'bug'; color = 'd73a4a'; description = '' }) }
            $context = New-TestContext -Values @('create', 'bug')
            Invoke-PlatformLabels -Context $context
            $script:GhResult.Data.skipped | Should -BeTrue
            Should -Invoke Invoke-GitHubMutation -Times 0
        }

        It 'labels edit patches the label' {
            Mock Invoke-GitHubApi { return [pscustomobject]@{ name = 'defect'; color = 'b60205'; description = '' } }
            $context = New-TestContext -Values @('edit', 'bug') -Overrides @{ NewName = 'defect'; Color = 'b60205' }
            Invoke-PlatformLabels -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Patch' -and $Endpoint -eq 'repos/owner/repo/labels/bug' }
        }

        It 'milestones create posts a due_on timestamp' {
            Mock Invoke-GitHubApi { return @() }
            $context = New-TestContext -Values @('create', 'v3.0') -Overrides @{ DueOn = '2027-01-31' }
            Invoke-PlatformMilestones -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Post' -and $Body['due_on'] -eq '2027-01-31T00:00:00Z' }
        }

        It 'milestones delete requires confirmation' {
            $context = New-TestContext -Values @('delete', '5') -Overrides @{ Yes = $true }
            Invoke-PlatformMilestones -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Delete' -and $Endpoint -eq 'repos/owner/repo/milestones/5' }
        }
    }

    Context 'projects' {
        It 'projects list parses GraphQL nodes' {
            Mock Invoke-GitHubApi {
                return [pscustomobject]@{ data = [pscustomobject]@{ repositoryOwner = [pscustomobject]@{ projectsV2 = [pscustomobject]@{ nodes = @([pscustomobject]@{ id = 'PVT_1'; number = 3; title = 'Roadmap'; url = 'https://example/p/3'; closed = $false; shortDescription = '' }) } } } }
            }
            $context = New-TestContext -Values @('list')
            Invoke-PlatformProjects -Context $context
            $script:GhResult.Data.count | Should -Be 1
            $script:GhResult.Data.projects[0].number | Should -Be 3
        }

        It 'projects add dry-run prints a GraphQL mutation' {
            Mock Invoke-GitHubMutation { return $null }
            $context = New-TestContext -Values @('add', '3', 'https://github.com/owner/repo/issues/8') -Overrides @{ DryRun = $true }
            Invoke-PlatformProjects -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Endpoint -eq 'graphql' -and $Body['query'] -like '*addProjectV2ItemById*' }
        }
    }

    Context 'secrets and variables' {
        It 'secrets list returns names only' {
            Mock Invoke-GitHubApi {
                return [pscustomobject]@{ secrets = @([pscustomobject]@{ name = 'NPM_TOKEN'; created_at = '2026-01-01'; updated_at = '2026-01-02' }) }
            }
            $context = New-TestContext -Values @('list')
            Invoke-PlatformSecrets -Context $context
            $script:GhResult.Data.secrets[0].name | Should -Be 'NPM_TOKEN'
            $script:GhResult.Data.secrets[0].Contains('value') | Should -BeFalse
        }

        It 'secrets delete targets organisation secrets with --org' {
            $context = New-TestContext -Values @('delete', 'NPM_TOKEN') -Overrides @{ Org = 'acme'; Yes = $true }
            Invoke-PlatformSecrets -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Delete' -and $Endpoint -eq 'orgs/acme/actions/secrets/NPM_TOKEN' }
        }

        It 'vars set patches an existing variable' {
            Mock Invoke-GitHubApi { return [pscustomobject]@{ name = 'NODE_ENV'; value = 'dev' } }
            $context = New-TestContext -Values @('set', 'NODE_ENV') -Overrides @{ Value = 'production' }
            Invoke-PlatformVars -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Patch' -and $Endpoint -eq 'repos/owner/repo/actions/variables/NODE_ENV' }
        }

        It 'vars delete uses the organisation endpoint' {
            $context = New-TestContext -Values @('delete', 'NODE_ENV') -Overrides @{ Org = 'acme'; Yes = $true }
            Invoke-PlatformVars -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Delete' -and $Endpoint -eq 'orgs/acme/actions/variables/NODE_ENV' }
        }
    }

    Context 'search and raw API' {
        It 'search code builds the search endpoint' {
            Mock Invoke-GitHubApi {
                return [pscustomobject]@{ total_count = 1; items = @([pscustomobject]@{ name = 'file.ps1'; path = 'src/file.ps1'; repository = [pscustomobject]@{ full_name = 'owner/repo' }; html_url = 'https://example/code' }) }
            }
            $context = New-TestContext -Values @('code', 'New-ToolException')
            Invoke-PlatformSearch -Context $context
            $script:GhResult.Data.type | Should -Be 'code'
            $script:GhResult.Data.totalCount | Should -Be 1
            Should -Invoke Invoke-GitHubApi -Times 1 -ParameterFilter { $Endpoint -like 'search/code?q=*New-ToolException*' }
        }

        It 'api GET returns the response and supports dry-run' {
            Mock Invoke-GitHubApi { return [pscustomobject]@{ login = 'octocat' } }
            $context = New-TestContext -Values @('user')
            Invoke-PlatformApi -Context $context
            $script:GhResult.Data.response.login | Should -Be 'octocat'

            $dry = New-TestContext -Values @('user') -Overrides @{ DryRun = $true }
            Invoke-PlatformApi -Context $dry
            $script:GhResult.Data.response | Should -BeNullOrEmpty
        }

        It 'api POST forwards a JSON body' {
            Mock Invoke-GitHubMutation { return [pscustomobject]@{ number = 10 } }
            $context = New-TestContext -Values @('repos/owner/repo/issues') -Overrides @{ Method = 'POST'; Body = '{"title":"Hello"}' }
            Invoke-PlatformApi -Context $context
            Should -Invoke Invoke-GitHubMutation -Times 1 -ParameterFilter { $Method -eq 'Post' -and $Endpoint -eq 'repos/owner/repo/issues' -and $Body.title -eq 'Hello' }
        }
    }

    Context 'output and cache helpers' {
        It 'structured output emits JSON with ok, verb, data and next command' {
            $options = [pscustomobject]@{ Action = 'run'; Json = $true; Compact = $false }
            $report = New-ExecutionReport
            $report.Quiet = $true
            Set-GhResult -Verb 'run list' -Data ([ordered]@{ count = 0; runs = @() }) -Next 'gh-tool run list'
            $script:GhStructuredOutput = 'json'
            $json = (Write-GhStructuredResult -Report $report -Options $options | Out-String)
            $parsed = $json | ConvertFrom-Json
            $parsed.ok | Should -BeTrue
            $parsed.verb | Should -Be 'run list'
            $parsed.suggestedNextCommand | Should -Be 'gh-tool run list'
        }

        It 'cache round-trips a GET response within the TTL' {
            $script:GhCacheTtl = 60
            $key = Get-GitHubCacheKey -Endpoint 'test/cache-endpoint' -Token 'token'
            Save-GitHubCache -Key $key -Content '{"value":42}'
            $cached = Read-GitHubCache -Key $key
            $cached | Should -Match '42'
            $script:GhCacheTtl = 0
            $cacheFile = Get-GitHubCachePath
            if (Test-Path -LiteralPath $cacheFile) { Remove-Item -LiteralPath $cacheFile -Force }
        }
    }
}
