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
