# gh-tool

A PowerShell Git and GitHub workflow tool with short verbs, safety checks, and an agent skill (`SKILL.md`).

`gh-tool.ps1` wraps everyday Git and GitHub work behind short commands such as `st`, `c`, `cm`, `sh`, `pr`, `oo`, `bp`, and `vc`. It handles staging, commits, pushes, pull requests, issues, tags, releases, repository setup, and account switching with one consistent interface.

## Highlights

- **Short verbs**: `st` status, `c` commit + push, `cm` local commit, `sh` branch + PR + auto-merge, `pr`, `mg`, `lo`, `df`, `oo` undo, `dr` doctor, and more.
- **Versioned commits (`vc`)**: auto `vX.Y.Z[letter]`, strictly lowercase template body with only populated sections, and automatic `CHANGELOG.md` entry with the short commit hash.
- **Safety built in**: secret scanning on staged changes, large-file and dependency-folder guards, pre-commit checks, undo journal, and dry-run previews.
- **Multiple GitHub accounts**: switch identities per repository or per run; PATs are stored locally, never in the repo.
- **Agent skill**: `SKILL.md` documents the mandatory workflow and full shortcut reference for coding agents.
- **Modular**: numbered PowerShell modules live in `gh-tool\` and stay next to `gh-tool.ps1`. A single-file bundle script is included.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- Git
- A GitHub personal access token (PAT) for remote operations

## Setup

Clone the repository, then run the tool from its folder:

```powershell
git clone https://github.com/drnx64/gh-tool.git
cd gh-tool
.\gh-tool.ps1 h
```

If script execution is blocked by policy:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\gh-tool.ps1 h
```

### Accounts file (template included)

The tool reads accounts from `gh-accounts.json` in the same folder as `gh-tool.ps1`. That file is local and ignored by Git.

Start from the template:

```powershell
Copy-Item .\gh-accounts.template.json .\gh-accounts.json
```

Edit `gh-accounts.json` and set the account `id` and `login` you want. Leave `token` empty and store the PAT interactively instead:

```powershell
.\gh-tool.ps1 at your-account-id
```

`at` prompts for the PAT with hidden input and saves it locally. On Windows the stored token is protected with DPAPI for the current user. You can also supply a token through the `GITHUB_TOKEN` or `GH_TOKEN` environment variable, or a local `.env` file.

Template fields:

| Field | Meaning |
|---|---|
| `version` | Accounts file format version (`1`). |
| `default` | Optional default account `id`. |
| `accounts` | List of accounts. |
| `accounts[].id` | Short local identifier used by `--account` and `au`. |
| `accounts[].login` | GitHub username for that account. |
| `accounts[].token` | Stored PAT. Leave blank in templates and commit history; let the tool fill it. |
| `accounts[].gitName` | Optional Git author name for commits made with this account. |
| `accounts[].gitEmail` | Optional Git author email for this account. |

**Never commit `gh-accounts.json`, `gh-tool.state.json`, `gh-tool.journal.json`, or `.env`.** They are listed in `.gitignore` and the commit secret scan also blocks `gh-accounts.json`.

### Optional `g` launcher

Install a short `g` command in your PowerShell profile:

```powershell
.\gh-tool.ps1 ins
```

Then open a new terminal and use `g h`, `g st`, `g vc "..."`, and so on. Remove it any time with `.\gh-tool.ps1 ins remove`.

## Versioned commits (`vc`)

```powershell
.\gh-tool.ps1 vc "feat(settings): add json import export" "whats new: import/export settings and pricing; why: users moving browsers had to re-enter everything; test: export then import the json file"
```

Preview without changing anything:

```powershell
.\gh-tool.ps1 vc "fix table widths" "bug fixes: clipped 3-digit numbers; ui: resizable columns" --dry-run --no-push
```

What `vc` does:

1. Finds the latest `vX.Y.Z[letter]` in `CHANGELOG.md` or commit history (ignoring `-dev` versions).
2. Calculates the next version:
   - `X` (major): massive milestones (>50 features + bug fixes), breaking changes, or major rewrites.
   - `Y` (minor): features / `whats new` items. Resets `Z` to `0` and drops any letter.
   - `Z` (patch): standard fixes and minor changes. Drops any letter and increments sequentially (`9 -> 10 -> 11`, never skips tens).
   - `[letter]` (hotfix/micro-fix): quick follow-up fixes on the same version. Increments `a -> b -> c ... z`; after `z` the next hotfix rolls to the next patch.
3. Builds a strictly lowercase conventional commit body containing `vX.Y.Z[letter]` and only populated sections: `breaking`, `whats new`, `bug fixes`, `refactor`, `perf`, `ui`, `deps`, `why`, `test`, `known issues`, `next`.
4. Commits the changes, then prepends `## vX.Y.Z[letter] (short_hash)` with the same sections to `CHANGELOG.md` and commits that as `docs(changelog): add vX.Y.Z[letter] (short_hash)`.
5. Pushes both commits unless `--no-push` is given.

Trigger a hotfix letter with `hotfix: ...`, `micro fix: ...`, or a `hotfix:` section label.

## Usage examples

```powershell
.\gh-tool.ps1 h                     # cheat sheet
.\gh-tool.ps1 h vc                  # help for one verb
.\gh-tool.ps1 st                    # status: branch, tree, ahead/behind, PRs
.\gh-tool.ps1 c fix login redirect  # stage all, commit, push current branch
.\gh-tool.ps1 cm add search box     # stage all and commit locally
.\gh-tool.ps1 sh add search box     # branch, commit, push, PR, auto-merge
.\gh-tool.ps1 lo 10                 # recent commits
.\gh-tool.ps1 df --stat             # working-tree diff summary
.\gh-tool.ps1 oo --yes              # undo the last tool action
.\gh-tool.ps1 dr                    # health check
.\gh-tool.ps1 rp 30                 # list repositories
.\gh-tool.ps1 in my-project --public  # create a repo and push the first commit
```

See [`gh-tool-commands.md`](gh-tool-commands.md) for the full command reference and [`SKILL.md`](SKILL.md) for the agent workflow and policy.

## Repository layout

```text
gh-tool.ps1                     entry point: help, parameters, module loader
gh-tool\                        numbered modules 01-23
  ...
  23-versioned-commit.ps1       vc: versioned commit template and changelog
tests\Invoke-GhToolTests.ps1    offline tests (temporary repos, never touches GitHub)
build-single-file.ps1           bundles everything into one file
gh-tool-commands.md             command reference
SKILL.md                        agent skill
gh-accounts.template.json       sanitized accounts file template (no PAT)
```

## Tests

The offline test suite uses temporary Git repositories and a local bare remote. It never contacts GitHub.

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhToolTests.ps1
```

Or with Windows PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhToolTests.ps1
```

## Security notes

- Do not commit PATs or local tool state. `.gitignore` excludes `gh-accounts.json`, `gh-tool.state.json`, `gh-tool.journal.json`, and `.env` files.
- `gh-accounts.template.json` contains no credentials; it is safe to commit.
- The tool scans staged changes for common secret patterns and blocks the commit on a hit.
- On Windows, stored PATs are encrypted with DPAPI for the current user and machine. On other platforms keep `gh-accounts.json` private (`chmod 600`).
- If a token is ever exposed, rotate it on GitHub immediately.

## License

No license file is included yet. Add one before redistributing if needed.
