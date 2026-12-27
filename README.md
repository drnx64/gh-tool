# gh-tool

A small PowerShell helper that makes Git and GitHub easier for humans **and AI coding agents**.

Instead of remembering long `git` and `gh` commands, you type short words like `st`, `c`, `cm`, `pr`, `oo`, or `vc`. The tool handles the rest, checks for mistakes (like accidentally committing a secret), and keeps your GitHub accounts separate from your project files.

It also includes `SKILL.md`, a ready-to-use instruction file for AI coding agents (OpenCode, Claude Code, Codex, etc.). When an agent reads it, it knows to use `gh-tool.ps1` for Git/GitHub work instead of guessing raw commands.

> **Does it save tokens?** It can help. The agent reads one short skill file and then uses compact verbs like `g st` or `g vc "..."`, so it does less trial-and-error and writes fewer long commands. It is not magic - the biggest win is consistency and safety, not a guaranteed token discount.

![30-second gh-tool demo](docs/demo.gif)

> 30-second tour: `st` -> `c` versioned commit -> `pr --checks` -> `run list` -> `release create` with `--json`/`--dry-run`. The GIF is a placeholder in this repository; replace `docs/demo.gif` with a fresh recording when the UI changes.

---

## Install without cloning

### PowerShell Gallery

```powershell
Install-Module gh-tool -Scope CurrentUser
```

`gh-tool.psd1` and `gh-tool.psm1` wrap the bundled `gh-tool.ps1` beside them.

### Scoop

Manifest: `packaging/scoop/gh-tool.json`.

```powershell
scoop bucket add drnx64 https://github.com/drnx64/scoop-bucket
scoop install gh-tool
```

### Winget

Manifest: `packaging/winget/drnx64.gh-tool.yaml` (update the release SHA256 before submitting).

```powershell
winget install drnx64.gh-tool
```

### Setup script fallback

`setup.ps1` downloads the ZIP or runs from a checkout, and re-running `-Update` is idempotent: it keeps `gh-accounts.json`, `gh-tool.state.json`, and `gh-tool.journal.json`.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 -Yes
```

### Install the `g` launcher and tab completion

Run this once after installing:

```powershell
gh-tool ins
```

---

## Why this over plain `gh`?

| Need | Plain `gh` | `gh-tool` |
|---|---|---|
| Commit safely | Remember to stage, scan, write a versioned message, update the changelog | `c fix login redirect` stages, secret-scans, writes the mandatory `vc` changelog entry and point state, commits, and pushes |
| Preview mutations | Re-run commands by hand or remember which flags are read-only | `--dry-run` on every verb prints the exact git command, REST call, or CLI call without changing anything |
| Agent output | Parse prose or run many `--json` flags with different schemas | Global `--json` gives one stable envelope with `ok`, `verb`, `data`, `warnings`, `dryRun`, and `suggestedNextCommand`; `--compact` gives TOON-like lines |
| Idempotent automation | 422 errors if a PR, release, label, or milestone already exists | Writes check existing releases, labels, milestones, variables, and PRs before posting and report `skipped` instead of duplicating |
| Workflows and checks | Several `gh run`, `gh pr checks`, and `gh api` commands | `run list`, `run view`, `run logs`, `run dispatch`, `run cancel`, `run rerun`, `checks`, `pr --checks`, `pr --watch` |
| Repo metadata | Separate `gh label`, `gh api`, and GraphQL snippets | `release`, `labels`, `milestones`, `projects` (Projects v2), `secrets`, `vars`, `search`, and raw `api` |
| Safety and accounts | One active token; accidental secret commits are easy | Per-repository account pins, secret scan, large-file guard, undo journal, rate-limit warnings, and masked PATs |

---

## What is inside

```text
setup.ps1                       installer: downloads, moves, updates SKILL.md, adds accounts; -Update and -Uninstall
gh-tool.ps1                     the main bundled script - always run this one
gh-tool\                        helper modules loaded by gh-tool.ps1 (keep this folder next to it)
gh-tool\29-platform.ps1         workflows, checks, releases, labels, milestones, projects, secrets, vars, search, api
gh-tool.psd1 / gh-tool.psm1     PowerShell Gallery module wrapper
packaging\scoop\gh-tool.json    Scoop manifest
packaging\winget\drnx64.gh-tool.yaml  Winget manifest
tests\Invoke-GhToolTests.ps1    offline integration tests (safe, never touches GitHub)
tests\GhTool.Platform.Tests.ps1 Pester tests mocking GitHub API calls per platform verb
gh-tool-commands.md             full command list
SKILL.md                        instructions for AI coding agents
gh-accounts.template.json       safe example accounts file (no real token)
build-single-file.ps1           optional: bundle everything into one file
.github\workflows\ci.yml        CI: Windows (PS 5.1 + 7), macOS, Linux; Pester + offline tests + bundle check
docs\demo.gif                   30-second demo placeholder
README.md                       this file
```

---

## New in 3.0: platform verbs and agent output

### Workflows, checks, releases, metadata

```powershell
# GitHub Actions
.\gh-tool.ps1 run list
.\gh-tool.ps1 run view 123456789
.\gh-tool.ps1 run logs 123456789
.\gh-tool.ps1 run dispatch ci.yml --ref main --inputs environment=staging
.\gh-tool.ps1 run watch 123456789 --timeout 900
.\gh-tool.ps1 run cancel 123456789
.\gh-tool.ps1 run rerun 123456789 --force   # failed jobs only

# Checks: PR number, commit ref, SHA, or current branch
.\gh-tool.ps1 checks 42
.\gh-tool.ps1 checks commit main
.\gh-tool.ps1 pr --checks
.\gh-tool.ps1 pr --watch --timeout 900

# Releases, labels, milestones
.\gh-tool.ps1 release list
.\gh-tool.ps1 release create v3.0.0 --title "v3.0.0" --notes "Highlights"
.\gh-tool.ps1 release delete v3.0.0 --yes
.\gh-tool.ps1 labels create bug --color d73a4a --description "Something is broken"
.\gh-tool.ps1 labels edit bug --new-name defect --color b60205
.\gh-tool.ps1 milestones create "v3.0" --due-on 2027-01-31
.\gh-tool.ps1 milestones edit 1 --title "v3.0.1"

# Projects v2 (GraphQL), secrets, variables
.\gh-tool.ps1 projects list --owner drnx64
.\gh-tool.ps1 projects view 1
.\gh-tool.ps1 projects add 1 https://github.com/owner/repo/issues/2
.\gh-tool.ps1 projects remove 1 PVTI_item_id --yes
.\gh-tool.ps1 secrets list
.\gh-tool.ps1 secrets set NPM_TOKEN --value s3cret
.\gh-tool.ps1 secrets delete NPM_TOKEN --yes
.\gh-tool.ps1 secrets list --org my-org
.\gh-tool.ps1 vars set NODE_ENV --value production
.\gh-tool.ps1 vars view NODE_ENV
.\gh-tool.ps1 vars delete NODE_ENV --yes

# Search and raw API
.\gh-tool.ps1 search repos gh-tool language:PowerShell
.\gh-tool.ps1 search code "New-ToolException" repo:drnx64/gh-tool
.\gh-tool.ps1 search issues "rate limit"
.\gh-tool.ps1 search prs "dry run" --owner drnx64
.\gh-tool.ps1 api rate_limit
.\gh-tool.ps1 api repos/OWNER/REPO/issues --method POST --body "{\"title\":\"Hello\"}"
```

Secret listing returns only names, timestamps, and scope; values are never fetched or printed. Setting a secret uses the `gh` CLI only for the libsodium sealed-box encryption step (`gh secret set`), keeping the tool dependency-free beyond Git and GitHub CLI.

### Global output and automation flags

| Flag | Behavior |
|---|---|
| `--json` | Stable envelope on stdout: `{ "ok": bool, "verb": "run list", "data": {...}, "warnings": [...], "dryRun": [...], "suggestedNextCommand": "..." }`. On failure `data` is `null` and `error.message`/`error.hint` are set. `fields` documents the stable data keys for the verb. |
| `--compact` | TOON-like line output for agents (`ok: true`, `verb: run list`, `data:`, `suggestedNextCommand: ...`). |
| `--dry-run` | Every mutating verb prints the exact `POST/PATCH/DELETE https://api.github.com/...` body, `GET ...` preview, or `gh secret set ...` call and changes nothing. |
| `--yes` | Answers destructive confirmations (`release delete`, `labels delete`, `milestones delete`, `projects remove`, `secrets delete`, `vars delete`) for scripts. |
| `--cache-ttl <seconds>` | Optional read-only GET cache in `gh-tool.cache.json` (keyed by endpoint + hashed token, max 100 entries). Mutations and dry runs never read or write the cache. |
| `--timeout <seconds>` | Watch timeout for `run watch`, `checks --watch`, and `pr --watch`. |
| `--ref`, `--inputs`, `--method`, `--body`, `--org`, `--owner`, `--color`, `--description`, `--title`, `--notes`, `--value`, `--checks`, `--prerelease`, `--due-on`, `--new-name` | Verb-specific long options, usable after any shortcut verb. |

Example agent call:

```powershell
.\gh-tool.ps1 run dispatch ci.yml --ref main --inputs environment=staging --dry-run --json
```

```json
{
  "ok": true,
  "verb": "run dispatch",
  "data": { "dispatched": false, "workflow": "ci.yml", "ref": "main", "inputs": { "environment": "staging" } },
  "dryRun": ["POST https://api.github.com/repos/OWNER/REPO/actions/workflows/ci.yml/dispatches {\"ref\":\"main\",\"inputs\":{\"environment\":\"staging\"}}"],
  "suggestedNextCommand": "gh-tool run list"
}
```

Rate limits are read from the `x-ratelimit-*` response headers on every call; below 10% remaining the tool prints one warning per run. Watch loops poll `CHECK_POLL_INTERVAL_SECONDS` (10s) until completion, failure, or `--timeout`.

### Tab completion and help examples

Install completion for `g` (verbs, every long flag, subcommands, branches/tags, account ids, and repository/PR names via `gh`):

```powershell
gh-tool ins
```

Show usage, copy-ready examples, and token scopes for one verb:

```powershell
gh-tool h run
```

### PAT scopes

| Scope | Classic PAT | Fine-grained PAT |
|---|---|---|
| Commit, push, open PR, merge, issues | `repo` | Contents: read/write, Pull requests: read/write, Issues: read/write |
| `run list/view/logs/watch`, `checks`, `pr --checks` | `repo` | Actions: read, Checks: read, Commit statuses: read, Contents: read |
| `run dispatch/cancel/rerun` | `repo` + `workflow` (workflow files) | Actions: read/write, Contents: read |
| `release list/view` | `repo` | Contents: read |
| `release create/delete` | `repo` | Contents: read/write |
| `labels`, `milestones` | `repo` | Issues: read/write |
| `projects` | `repo` + `project` + org read/write for org boards | Projects: read/write, org Projects: read/write |
| `secrets` / `vars` (repository) | `repo` | Secrets: read/write, Variables: read/write |
| `secrets` / `vars` (`--org`) | `admin:org` | Organization Secrets/Variables: read/write |
| `search` | `repo` for private results; public search works read-only | Metadata/Contents read for private code search |
| `api` | Scopes required by the endpoint | Whatever the endpoint requires |

Check every stored PAT:

```powershell
gh-tool av
```

See which account is active:

```powershell
gh-tool ac
```

### Tests and CI

- `tests\Invoke-GhToolTests.ps1`: offline end-to-end tests using throwaway Git repositories (31 cases).
- `tests\GhTool.Platform.Tests.ps1`: Pester tests that mock `Invoke-GitHubApi` and `Invoke-GitHubMutation` per platform verb (workflows, checks, releases, labels, milestones, Projects v2, secrets, variables, search, raw API, JSON output, cache).
- `.github\workflows\ci.yml` runs Pester on Windows PowerShell 5.1, PowerShell 7 on Windows/macOS/Linux, plus the offline suite, parse checks, and a bundle freshness check.

---

## Requirements

- Windows, macOS, or Linux with **PowerShell 5.1+ or PowerShell 7+**
- **Git** installed and available in your terminal
- A **GitHub Personal Access Token (PAT)** only if you want to push, open pull requests, create issues, manage releases, etc.
- Local commands like `st`, `lo`, `df`, `cm`, `ss`, `oo`, and `vc --no-push` work without a token.

---

## Quick setup (interactive)

The fastest way to install is `setup.ps1`. It walks you through everything:

1. downloads gh-tool and lets you pick the install folder (User folder, Documents, Downloads, or a custom path)
2. copies the files there and updates `SKILL.md` so the agent skill points to the new location
3. optionally installs the skill for OpenCode, Claude Code, and/or Codex
4. asks for your GitHub username and shows a prefilled classic-token link, then stores the PAT with hidden input
5. asks whether you want to add another GitHub account (default is no)
6. optionally installs the `g` launcher and runs the `dr` health check

### Option A - download only `setup.ps1`

Download [`setup.ps1`](https://raw.githubusercontent.com/drnx64/gh-tool/main/setup.ps1) and save it anywhere, then run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

### Option B - run from a clone

```powershell
git clone https://github.com/drnx64/gh-tool.git
cd .\gh-tool
.\setup.ps1
```

### Option C - one-liner (download and run automatically)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/drnx64/gh-tool/main/setup.ps1 | iex"
```

With PowerShell 7:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/drnx64/gh-tool/main/setup.ps1 | iex"
```

This downloads `setup.ps1` from GitHub and runs it right away. If you prefer to inspect the script first, use Option A or B instead.

When run from inside a clone, setup copies that checkout to the location you choose and leaves the original clone untouched.

The token link uses a classic token with `repo` and `workflow` scopes prefilled. Choose **No expiration** so the tool keeps working. The script asks before moving anything and never prints or uploads your PAT; on Windows, tokens are encrypted with DPAPI by `gh-tool.ps1` itself.

If PowerShell blocks the script, use the `-ExecutionPolicy Bypass` form shown in Option A.

### Updating and uninstalling

Update an existing install in place. The tool files are replaced with the latest copy from GitHub, while `gh-accounts.json`, `gh-tool.state.json`, and `gh-tool.journal.json` are kept and `SKILL.md` is re-patched to the install path:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 -Update -Yes
```

You can also update from the tool itself (`--dry-run` previews the update):

```powershell
.\gh-tool.ps1 up --apply
```

Run it without `--apply` to only check for a newer version:

```powershell
.\gh-tool.ps1 up
```

On the first use each calendar day, gh-tool also checks the `updateUrl` setting for a newer version (the last check is remembered in `gh-tool.state.json`). If one is available it says so and asks `Update now? [Y/n]` - press Enter or `y` to update, `n` to skip. This automatic check runs at most once per day; running `up` yourself always checks.

Remove the tool files, the `g` launcher block, and installed agent skill copies:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 -Uninstall
```

Uninstall keeps your accounts, settings, and undo history by default. Add `-RemoveData` to delete those three files too. Use `-InstallRoot <path>` when the tool is not in the default folder.

---

## Step-by-step setup

### Step 1 - Get the files

Option A: clone with Git:

```powershell
git clone https://github.com/drnx64/gh-tool.git
```

Option B: download the repository ZIP from GitHub and extract it anywhere.

### Step 2 — Choose where to keep the folder

Keep the whole folder together. `gh-tool.ps1` needs the `gh-tool\` folder next to it.

**Recommended:** put it outside your project repositories, for example:

```text
C:\Users\<you>\Tools\gh-tool\
C:\Users\<you>\Projects\.opencode\gh-tool\
```

Why outside? Because your accounts file (`gh-accounts.json`) will live in this folder. Keeping it outside your projects makes it much harder to accidentally commit your PAT.

If you must put it inside a project, make sure that project's `.gitignore` contains:

```gitignore
gh-accounts.json
gh-tool.state.json
gh-tool.journal.json
.env
```

Example move on Windows:

```powershell
New-Item -ItemType Directory -Force "$HOME\Tools" | Out-Null
Move-Item .\gh-tool "$HOME\Tools\gh-tool"
cd "$HOME\Tools\gh-tool"
```

### Step 3 — Run the help command once

```powershell
.\gh-tool.ps1 h
```

If Windows blocks scripts, run it with a temporary bypass:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\gh-tool.ps1 h
```

You should see the cheat sheet of verbs. To see details for one verb:

```powershell
.\gh-tool.ps1 h vc
.\gh-tool.ps1 h st
```

### Step 4 — Create your accounts file (with a fake example first)

The tool reads GitHub accounts from `gh-accounts.json` in the same folder as `gh-tool.ps1`.

Copy the safe template:

```powershell
Copy-Item .\gh-accounts.template.json .\gh-accounts.json
```

Now open `gh-accounts.json` in any text editor. Here is a **fake example** (do not use these values as real credentials):

```json
{
  "version": 1,
  "default": "demo-account",
  "accounts": [
    {
      "id": "demo-account",
      "login": "demo-user",
      "token": "",
      "gitName": "Demo User",
      "gitEmail": "demo-user@users.noreply.github.com"
    }
  ]
}
```

What the fields mean:

| Field | Example (fake) | What it does |
|---|---|---|
| `id` | `demo-account` | Short nickname you use inside the tool (`--account demo-account`, `au demo-account`). |
| `login` | `demo-user` | Your real GitHub username. |
| `token` | empty | Leave empty. You will paste the PAT privately in the next step. |
| `gitName` | `Demo User` | Optional name used for commits made with this account. Defaults to the GitHub login. |
| `gitEmail` | `demo-user@users.noreply.github.com` | Optional email used for commits with this account. Defaults to `<login>@users.noreply.github.com`. |
| `default` | `demo-account` | Which account is active by default. Can be empty. |

If `gitName` or `gitEmail` is empty, gh-tool fills it from the account's `login`: the name defaults to the login and the email defaults to `<login>@users.noreply.github.com`.

You can also add an account from the command line:

```powershell
.\gh-tool.ps1 aa demo-account
```

That creates an account whose `id` and `login` are both `demo-account`. You can edit `login` in the JSON if you want a different GitHub username.

### Step 5 — Add the PAT privately

**Never put a real PAT into a file you will commit or share.**

On your computer, create a GitHub token:

1. Go to <https://github.com/settings/tokens>
2. Create a **classic token** with `repo` scope, or a **fine-grained token** with read/write access to **Contents**, **Pull requests**, and **Issues** (and whatever else you need).
3. Copy the token.
4. Run the hidden prompt and paste it when asked:

```powershell
.\gh-tool.ps1 at demo-account
```

When prompted for the token, paste something like `YOUR_PAT_HERE` — in real life, paste your actual token. The input is hidden. On Windows the tool encrypts the stored token with Windows DPAPI, so only your Windows user on that machine can read it.

Alternative: set an environment variable instead of storing a token:

```powershell
$env:GITHUB_TOKEN = "YOUR_PAT_HERE"
```

Or use a local `.env` file (already ignored by `.gitignore`). Never commit `.env`.

Check your accounts:

```powershell
.\gh-tool.ps1 ac          # list accounts (never prints the PAT)
.\gh-tool.ps1 au demo-account   # make demo-account the default
.\gh-tool.ps1 av          # check tokens: owner, scopes, expiry
```

If you have multiple accounts, choose one for a single command:

```powershell
.\gh-tool.ps1 st --account demo-account
```

Or pin an account to one repository:

```powershell
.\gh-tool.ps1 ap demo-account
```

### Step 6 — Test it inside a Git repository

Open a project folder that is a Git repository, then run:

```powershell
& "$HOME\Tools\gh-tool\gh-tool.ps1" st
```

You should see the branch, working tree status, ahead/behind count, remote owner, account, and open pull requests.

Run the health check if something looks wrong:

```powershell
& "$HOME\Tools\gh-tool\gh-tool.ps1" dr
```

### Step 7 — Optional: install the short `g` command

```powershell
.\gh-tool.ps1 ins
```

Open a new PowerShell window afterwards. Then you can type:

```powershell
g h
g st
g c fix typo in readme
g vc "fix table widths"
```

Remove the shortcut any time with:

```powershell
.\gh-tool.ps1 ins remove
```

### Step 8 — Use it with an AI coding agent

`SKILL.md` tells an AI agent how to use the tool correctly.

1. Open `SKILL.md` and update the path near the top to match where you put the folder. For example, if your script is at `C:\Users\you\Tools\gh-tool\gh-tool.ps1`, replace the example path with that path.
2. Put the skill where your agent looks for skills. For OpenCode, for example:

```text
<your-home>\.opencode\skills\gh-tool\SKILL.md
```

3. Start a new agent session and ask it to read the skill, or simply point it at the file:

```text
Read C:\Users\you\Tools\gh-tool\SKILL.md and use gh-tool.ps1 for all Git and GitHub work in this project.
```

4. The skill tells the agent to run `h` first, check status with `st`, and use `gh-tool` verbs instead of raw `git commit` / `git push`.

---

## Accounts file: full example and rules

A multi-account example (all fake):

```json
{
  "version": 1,
  "default": "work-account",
  "accounts": [
    {
      "id": "work-account",
      "login": "demo-work-user",
      "token": "",
      "gitName": "Demo Work",
      "gitEmail": "demo-work-user@users.noreply.github.com"
    },
    {
      "id": "personal-account",
      "login": "demo-personal-user",
      "token": "",
      "gitName": "Demo Personal",
      "gitEmail": "demo-personal-user@users.noreply.github.com"
    }
  ]
}
```

Rules:

- `gh-accounts.json` is local only. Never upload it, commit it, paste it into chat, or share screenshots of it.
- `gh-accounts.template.json` is safe to commit because it contains no real tokens.
- `gh-tool.state.json` and `gh-tool.journal.json` are also local state — ignore/delete them as needed, never commit them.
- If a token is ever leaked, revoke it on GitHub immediately and create a new one.
- On Windows, prefer `at <id>` so the token is stored encrypted instead of plain text.

---

## Sample commands

Run from inside your project folder. If you installed the `g` launcher, replace `.\gh-tool.ps1` with `g`.

### Everyday basics

```powershell
.\gh-tool.ps1 h                 # show all commands
.\gh-tool.ps1 h vc              # help for one command
.\gh-tool.ps1 st                # what branch am I on? any changed files?
.\gh-tool.ps1 lo 10             # last 10 commits
.\gh-tool.ps1 df                # show my uncommitted changes
.\gh-tool.ps1 df --staged       # show staged changes only
.\gh-tool.ps1 df --stat         # changed files summary
.\gh-tool.ps1 dr                # health check
```

Commands that talk to the GitHub API show the remaining request quota at the end, for example `Rate       [4982/5000]`. It comes from the API response headers, so it does not spend an extra request to display.

### Commit and push

Every commit uses the mandatory versioned `vc` template: a conventional title, a `vX.Y.Z[letter]` body line, and optional lowercase sections. `c`, `cm`, and `sh` all run `vc` automatically; any other commit message must obey the same template or the tool rejects it.

```powershell
.\gh-tool.ps1 c fix login redirect       # stage all, versioned commit (vc), push current branch
.\gh-tool.ps1 cm add search box          # stage all, versioned commit locally (no push)
.\gh-tool.ps1 c fix typo --dry-run       # preview what would happen
.\gh-tool.ps1 sh add search box          # branch, versioned commit, push, open PR, auto-merge
.\gh-tool.ps1 pr Add dark mode           # push branch and open a pull request
.\gh-tool.ps1 am fix message             # fold changes into last commit and force-push safely
.\gh-tool.ps1 un                         # undo last commit, keep changes staged
.\gh-tool.ps1 oo --yes                   # undo the last tool action
.\gh-tool.ps1 oo list                    # show undo history
```

### Versioned commits (`vc`) with automatic changelog

`vc` calculates the next version, writes a short, plain commit title, puts the details in the body sections, writes the same version and sections into `CHANGELOG.md` plus the point state, commits everything in one commit, and pushes. Keep the subject short and straight to the point; put the detail in the section arguments so it lands in the body instead of the title. The generated changelog entry does not add points.

Unless the user requests another changelog template, `CHANGELOG.md` uses this format (no commit hash, since the changelog is in the same commit):

```markdown
# **≡ CHANGELOG**

---

## [ v1.2.4c ]

**⬩ whats new**

- item

**⬩ bug fixes**

- item

---
```

Simple patch fix:

```powershell
.\gh-tool.ps1 vc "fix table widths"
```

Feature with details:

```powershell
.\gh-tool.ps1 vc "feat(settings): add json import export" "whats new: import/export settings and pricing; why: users moving browsers had to re-enter everything; test: export then import the json file"
```

Preview without changing anything:

```powershell
.\gh-tool.ps1 vc "fix table widths" "bug fixes: clipped 3-digit numbers; ui: resizable columns" --dry-run
```

Keep the commit local:

```powershell
.\gh-tool.ps1 vc "fix table widths" "bug fixes: clipped 3-digit numbers" --no-push
```

Hotfix letter version (`v1.2.10` -> `v1.2.10d` -> `v1.2.10e` for 0.50 points each):

```powershell
.\gh-tool.ps1 vc "hotfix: fix clipped total column" "hotfix: total was cut off on narrow screens" --no-push
```

Version rules used by `vc` (point-based, so small changes do not skip `Z`):

- `vX.Y.Z[letter]`
- Each section item earns points from its category range (short items 1-3 words take the minimum, 4-7 words the midpoint, 8+ words the maximum):
  - `whats new`: 4.0 - 8.0 points
  - `perf`, `ui`: 1.0 - 3.0 points
  - `refactor`: 1.0 - 2.0 points
  - `bug fixes`, `deps`: 0.5 - 1.0 points
  - `test`: 0.25 - 0.5 points
  - `breaking`, `why`, `known issues`, `next`: metadata only (`breaking` triggers a major bump)
- Points accumulate in `.gh-tool-version.json` across releases since the last minor/major bump.
- **X (major):** breaking changes, major rewrites, or >50 features + bug fixes; resets Y, Z and the letter.
- **Y (minor):** only when accumulated points reach **100.0**; the remainder carries over and Z resets to 0. A feature release normally bumps Z so patches are not skipped.
- **Z (patch):** any normal release worth **1.0 or more points** below the 100.0 threshold increments Z by one (`9 -> 10 -> 11`, never skips tens). Whole-point releases drop the letter; fractional releases keep the numeric bump and add the fraction letter.
- **letter (patch letter):** the fractional part of the release points selects a letter: `a` 0.01-0.14, `b` 0.15-0.28, `c` 0.29-0.42, `d` 0.43-0.56, `e` 0.57-0.70, `f` 0.71-0.85, `g` 0.86-0.99. A fractional release under 1.0 point keeps the current patch and takes its band letter (`0.50 -> d`, `0.63 -> e`). If that letter is not newer than the current one, advance to the next letter; after `g` (or a legacy higher letter), roll to the next patch Z. Explicit `hotfix:`/`micro fix:` always uses a letter.
- **Examples:** `0.50` points -> `v1.2.3d`; `0.63` points -> `v1.2.3e`; `6.38` points -> `v1.2.4c`; `2.00` points -> `v1.2.4`.
- The commit body, `CHANGELOG.md` entry (`## [ vX.Y.Z[letter] ]` with `**⬩ section**` blocks for the same sections), and `.gh-tool-version.json` point state are all in the same `vc` commit. If the latest version changes outside `vc`, or the threshold/state format changes, accumulation resets.
- Only the populated body sections add points; writing or updating the changelog never adds points.
- Only filled sections appear in the commit body and `CHANGELOG.md`: `breaking`, `whats new`, `bug fixes`, `refactor`, `perf`, `ui`, `deps`, `why`, `test`, `known issues`, `next`

### Branches and history

```powershell
.\gh-tool.ps1 br add-login-page          # switch to branch or create it
.\gh-tool.ps1 br -                       # go back to previous branch
.\gh-tool.ps1 bl                         # list local branches
.\gh-tool.ps1 ck main                    # check out an existing branch/tag/commit
.\gh-tool.ps1 bd old-feature             # delete a branch locally and remotely
.\gh-tool.ps1 cl                         # clean up merged local branches
.\gh-tool.ps1 gw feature-a               # worktree for feature-a beside this repo
.\gh-tool.ps1 gw add feature-b --from main  # same, starting from main
.\gh-tool.ps1 gw                         # list worktrees
.\gh-tool.ps1 gw remove feature-a        # remove a worktree (dirty needs --force)
.\gh-tool.ps1 gw prune                   # clear stale worktree records
.\gh-tool.ps1 sy                         # fetch and fast-forward current branch
.\gh-tool.ps1 pl                         # pull with rebase and autostash
.\gh-tool.ps1 rb main                    # rebase onto main
.\gh-tool.ps1 rv abc123                  # revert a commit and push the revert
.\gh-tool.ps1 ss work in progress        # stash everything
.\gh-tool.ps1 sl                         # list stashes
.\gh-tool.ps1 sp                         # pop latest stash
.\gh-tool.ps1 us file.txt                # unstage a file, keep edits
.\gh-tool.ps1 rs file.txt                # discard changes to a file (asks first)
```

### Pull requests, issues, and releases

```powershell
.\gh-tool.ps1 pv                         # status of current PR
.\gh-tool.ps1 pv 12                      # status of PR #12
.\gh-tool.ps1 wt 12                      # wait for PR checks
.\gh-tool.ps1 mg 12                      # merge PR #12 and clean up branch
.\gh-tool.ps1 co 12 looks good           # comment on PR/issue #12
.\gh-tool.ps1 cx 12                      # close PR/issue #12
.\gh-tool.ps1 ro 12                      # reopen PR/issue #12
.\gh-tool.ps1 lb 12 bug,urgent           # add labels
.\gh-tool.ps1 rr 12 demo-reviewer        # request reviewers
.\gh-tool.ps1 is App crashes on save --issue-body "Steps to reproduce..."   # create issue
.\gh-tool.ps1 il                         # list open issues
.\gh-tool.ps1 wf                         # recent CI runs
.\gh-tool.ps1 rn                         # re-run failed CI jobs
.\gh-tool.ps1 tg v1.2.0                  # create and push a tag
.\gh-tool.ps1 rel v1.2.0                 # tag + publish a GitHub release
.\gh-tool.ps1 bp minor                   # bump version, changelog, tag, release
```

### Repositories and accounts

```powershell
.\gh-tool.ps1 rp 30                      # list your repositories
.\gh-tool.ps1 in                        # new project wizard (name, visibility, ignore templates)
.\gh-tool.ps1 in my-project --public     # create GitHub repo + first commit + push
.\gh-tool.ps1 cn owner/repo              # clone a repository
.\gh-tool.ps1 fk owner/repo              # fork a repository
.\gh-tool.ps1 vs private                 # change current repo visibility
.\gh-tool.ps1 ac                         # list accounts
.\gh-tool.ps1 aa demo-account            # add an account
.\gh-tool.ps1 at demo-account            # paste and store its PAT (hidden)
.\gh-tool.ps1 au demo-account            # set default account
.\gh-tool.ps1 av                         # verify tokens
.\gh-tool.ps1 ap demo-account            # pin account to this repo
.\gh-tool.ps1 an old-id=new-id           # rename an account
.\gh-tool.ps1 ar old-id                  # remove an account and its PAT
.\gh-tool.ps1 ab                         # password-encrypted backup of accounts
.\gh-tool.ps1 ab restore backup.json     # restore accounts from a backup
.\gh-tool.ps1 hk install                 # pre-commit hook that runs the secret scan
```

### Settings and extra helpers

```powershell
.\gh-tool.ps1 cfg                        # show tool settings
.\gh-tool.ps1 cfg mergeMethod squash     # default merge style
.\gh-tool.ps1 mr st                      # run status in every repo under this folder
.\gh-tool.ps1 pk                         # pick a branch/stash from a list
.\gh-tool.ps1 sk                         # show stacked branches
.\gh-tool.ps1 sk layer-two               # add a stacked branch on top
.\gh-tool.ps1 ins show                   # show the g launcher code without installing
.\gh-tool.ps1 up                         # check for a newer version
.\gh-tool.ps1 up --apply                 # download and install the newer version (data files kept)
.\gh-tool.ps1 skill list                 # show agent skill locations and install state
.\gh-tool.ps1 skill install opencode     # install SKILL.md for an agent (or claude, codex, all)
.\gh-tool.ps1 skill path                 # print the source SKILL.md path
```

Local-only commands (no token needed): `h`, `ver`, `st`, `lo`, `df`, `cm`, `un`, `oo`, `ss`, `sp`, `sl`, `us`, `rs`, `br`, `ck`, `bl`, `gw`, `sc`, `hk`, `vc --no-push`, `dr`, and similar read/local verbs.

Commands that contact GitHub (need a token): `c`, `sh`, `pr`, `mg`, `pv`, `wt`, `is`, `il`, `wf`, `rn`, `tg`, `rel`, `bp`, `rp`, `in`, `cn`, `fk`, `vs`, `ac`/`av` etc.

---

## Using it with AI agents

The included `SKILL.md` is written as an agent skill. It explains:

- run `h` first, then `st`
- use short verbs instead of raw `git` / `gh` commands
- never read, print, or commit `gh-accounts.json`, state, journal, or `.env`
- when to ask for approval (force-push, merge, destructive actions)
- how to use `vc` for versioned commits and changelogs

Typical agent prompt:

```text
Use the gh-tool skill at C:\Users\you\Tools\gh-tool\SKILL.md for all Git and GitHub actions in this project. Check status first, then commit my changes with a good message.
```

The agent cannot answer interactive prompts like `at` (hidden PAT input). A human should run `at` once. The agent can run non-interactive verbs with `--yes` only where appropriate.

If you move the tool to another folder, update the script path inside `SKILL.md` so the agent knows where `gh-tool.ps1` lives. List installed agent skills:

```powershell
.\gh-tool.ps1 skill list
```

`skill install <target>` copies the patched file, and `up --apply` or `setup.ps1 -Update` re-patches it automatically after an update.

---

## Can I expand it?

Yes. The tool is modular and designed to grow.

- **Add a new shortcut/verb:** create a new numbered module in `gh-tool\`, for example `25-my-feature.ps1`, register a quick action with `Register-QuickAction`, and add a shortcut with `Register-ShortcutEntry`. Then rebuild the bundled script:

```powershell
.\build-single-file.ps1 -OutputPath .\gh-tool.ps1
```
- **Add project-specific behavior:** create `.gh-tool.json` at a repository root to set `mergeMethod`, `protectedBranches`, `maxFileMegabytes`, or `preCommit` commands such as `npm test`.
- **Add new `vc` sections or bump rules:** edit `gh-tool\23-versioned-commit.ps1`.
- **Add agent instructions:** extend `SKILL.md` with your own rules, or make a new skill that calls this tool.
- **Add tests:** put offline test cases in `tests\Invoke-GhToolTests.ps1`; they use temporary repos and a local bare remote.

Example shape of a new verb module:

```powershell
# gh-tool\25-hello.ps1
function Invoke-QuickHello {
    param([Parameter(Mandatory)]$Context)
    Write-Host "Hello from gh-tool!"
}

Register-QuickAction -Name 'hello' -Handler 'Invoke-QuickHello' -Scope 'none'
Register-ShortcutEntry (New-ShortcutEntry 'hi' 'Tool' 'hi' 'print a greeting' {
        param($Words)
        return (New-ActionParameters 'hello' $Words)
    })
```

---

## Tests

Offline tests never contact GitHub. They create temporary repositories and a local bare remote.

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhToolTests.ps1
```

or with Windows PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhToolTests.ps1
```

---

## Security notes

- Never commit `gh-accounts.json`, `gh-tool.state.json`, `gh-tool.journal.json`, or `.env`.
- `gh-accounts.template.json` has no credentials and is safe to commit.
- The tool scans staged changes for common secret patterns and blocks commits that look risky.
The offline suite runs the same way on Linux and macOS with `pwsh`, and on Windows with both PowerShell 7 (`pwsh`) and Windows PowerShell 5.1 (`powershell`). The GitHub Actions workflow in `.github/workflows/ci.yml` checks that matrix, keeps `setup.ps1` ASCII-only, parses the scripts, and verifies the bundled `gh-tool.ps1` matches the modules.

- On Windows, stored tokens are encrypted with DPAPI for your user and machine.
- On other systems, keep `gh-accounts.json` private (`chmod 600`) or use environment variables.
- If a token is exposed, revoke it on GitHub right away.

---

## License

MIT - see [LICENSE](./LICENSE).
