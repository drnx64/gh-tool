# PowerShell Gallery entry point for gh-tool.
# The bundled script next to this module is invoked with the original arguments
# so every shortcut and long option keeps working exactly as when run directly.
function gh-tool {
    $scriptPath = Join-Path $PSScriptRoot 'gh-tool.ps1'
    if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
        throw "gh-tool.ps1 was not found next to the module at $PSScriptRoot."
    }
    & $scriptPath @args
    $global:LASTEXITCODE = $LASTEXITCODE
}

Export-ModuleMember -Function gh-tool
