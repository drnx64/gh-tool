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
