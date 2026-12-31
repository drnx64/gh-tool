# **≡ CHANGELOG**

---

## [ v0.2.5c ]

**⬩ whats new**

- standalone push verb with force lease support
- owner matched account selection and mismatch warnings
- versioned commit point explanation and recalculation

**⬩ test**

- cover push account selection explain recalc

---

## [ v0.2.4d ]

**⬩ bug fixes**

- derive commit points from changelog and remove legacy state file

**⬩ why**

- agents must inspect staged diff and follow the mandatory scoring rules

**⬩ test**

- update offline versioned commit tests and pester suite

---

## [ v0.2.3g ]

---

## [ v0.2.3f ]

---

## [ v0.2.3e ]

---

## [ v0.2.3d ]

---

## [ v0.2.3c ]

**⬩ bug fixes**

- issue creation and comments detect an existing identical write

**⬩ test**

- offline suite and pester stay green

---

## [ v0.2.2 ]

**⬩ whats new**

- workflow runs, checks, releases, labels, milestones, projects, secrets, variables, search, raw api
- json compact cache ttl dry run output
- install manifests and pester tests

---

## [ v0.2.1d ]

**⬩ bug fixes**

- replace the big diamond with the small diamond in changelog entries

**⬩ test**

- read changelog as utf-8 in tests for powershell 5.1

---

## [ v0.2.0a ]

**⬩ whats new**

- format changelog entries with bracketed versions, star sections, and separators

**⬩ bug fixes**

- migrate existing changelog entries to the template

**⬩ test**

- assert generated changelog matches the template

---

## [ v0.1.6d ]

**⬩ bug fixes**

- keep changelog, point state, and changes in one vc commit

**⬩ why**

- separate changelog commits duplicated history

**⬩ test**

- assert one commit contains code, changelog, and state

---

## [ v0.1.5f ]

**⬩ whats new**

- fractional point bumps map to letters a-g

**⬩ bug fixes**

- fix ci workflow matrix shell expression

---

## [ v0.1.4c ]

**⬩ whats new**

- c cm sh now run vc

**⬩ why**

- every commit body must obey the versioned template

**⬩ test**

- offline tests 29 passed

---

## [ v0.1.3d ]

**⬩ whats new**

- use github noreply email for account commit identities

**⬩ why**

- accounts without explicit gitname and gitemail fell back to the global git identity which could be an unmatched example email

**⬩ test**

- pwsh test suite 28 passed and gh-tool ac shows noreply logins

---

## [ v0.1.2f ]

**⬩ why**

- small fixes scored fractional points but still advanced numeric z, so patch letters never appeared automatically. releases under 1.0 point now bump the next musical-note letter (a-g), while 1.0+ points advance z and explicit hotfixes still use letters.

**⬩ test**

- pwsh -noprofile -executionpolicy bypass -file .\tests\invoke-ghtooltests.ps1 (updated vc expectations; 27 passed before final assertion fix)

---

## [ v0.1.2e ]

**⬩ why**

- the 10-point threshold bumped minor on large feature releases; patches now absorb normal releases and old point state resets via the new format/threshold fields. api responses also expose x-ratelimit headers so each command can show [remaining/limit] without an extra request.

**⬩ test**

- pwsh -noprofile -executionpolicy bypass -file .\tests\invoke-ghtooltests.ps1 (27 passed, 0 failed); gh-tool st shows rate [4990/5000]

---

## [ v0.1.2d ]

**⬩ why**

- small changes jumped minor versions and skipped patches; points now accumulate toward a 10-point minor threshold while hotfixes use musical-note letters a-g.

**⬩ test**

- pwsh -noprofile -executionpolicy bypass -file .\tests\invoke-ghtooltests.ps1 (26 passed, 0 failed)

---

## [ v0.1.2c ]

**⬩ whats new**

- run offline tests on linux, macos, windows powershell 7, and windows powershell 5.1
- check the single-file bundle and ascii-only setup script in ci
- fix cross-platform path handling in setup and tests
- ignore gh-accounts backup file in git

**⬩ test**

- run suite under windows powershell 5.1

---

## [ v0.1.1d ]

**⬩ whats new**

- add git worktree commands
- add gw to list, add, remove, and prune git worktrees
- store new worktrees under repo-parent repo-worktrees branch by default
- create the branch from --from or head when missing
- refuse to remove dirty worktrees unless --force

**⬩ test**

- cover gw dry run, add, list, and remove

---

## [ v0.1.0c ]

**⬩ whats new**

- add encrypted account backup and secret-scan hook
- add ab to create and restore a password-encrypted backup of all accounts
- add hk to install, check, and remove a pre-commit hook that runs the secret scan for plain git commits
- keep the backup file out of the update cleanup list

**⬩ test**

- cover account backup roundtrip and hook install/remove

---

## [ v0.0.4c ]

**⬩ whats new**

- add new project wizard
- run in with no name for a guided setup of name, description, visibility, and gitignore templates
- show a summary and ask to confirm before creating anything
- skip the prompts with --yes or when input is not interactive

**⬩ test**

- cover in dry-run planning

---

## [ v0.0.3d ]

**⬩ whats new**

- add update, skill, and uninstall commands
- add up --apply to replace tool files while keeping accounts, settings, and undo history
- add skill list, install, and path for agent skill files
- add setup.ps1 -update and -uninstall with -removedata
- check for updates once a day on first use and ask before installing

**⬩ bug fixes**

- fix vc splitting when the title starts with a conventional prefix
- keep the title short and put details in the body

**⬩ test**

- cover skill, up, up --apply, and vc section splitting

---

## [ v0.0.2a ]

---

## [ v0.0.2 ]

**⬩ whats new**

- add interactive setup script and mit license

---

## [ v0.0.1b ]

---

## [ v0.0.1a ]
