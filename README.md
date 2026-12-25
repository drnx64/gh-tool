# gh-tool

A small PowerShell helper that makes Git and GitHub easier for humans **and AI coding agents**.

Instead of remembering long `git` and `gh` commands, you type short words like `st`, `c`, `cm`, `pr`, `oo`, or `vc`. The tool handles the rest, checks for mistakes (like accidentally committing a secret), and keeps your GitHub accounts separate from your project files.

It also includes `SKILL.md`, a ready-to-use instruction file for AI coding agents (OpenCode, Claude Code, Codex, etc.). When an agent reads it, it knows to use `gh-tool.ps1` for Git/GitHub work instead of guessing raw commands.

> **Does it save tokens?** It can help. The agent reads one short skill file and then uses compact verbs like `g st` or `g vc "..."`, so it does less trial-and-error and writes fewer long commands. It is not magic — the biggest win is consistency and safety, not a guaranteed token discount.

---

## What is inside

```text
setup.ps1                       installer: downloads, moves, updates SKILL.md, adds accounts; -Update and -Uninstall
gh-tool.ps1                     the main script - always run this one
gh-tool\                        helper modules loaded by gh-tool.ps1 (keep this folder next to it)
tests\Invoke-GhToolTests.ps1    offline tests (safe, never touches GitHub)
gh-tool-commands.md             full command list
SKILL.md                        instructions for AI coding agents
gh-accounts.template.json       safe example accounts file (no real token)
build-single-file.ps1           optional: bundle everything into one file
README.md                       this file
```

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

You can also update from the tool itself: `.\gh-tool.ps1 up --apply` (add `--dry-run` to preview). Run `up` without `--apply` to only check for a newer version.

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

If you move the tool to another folder, update the script path inside `SKILL.md` so the agent knows where `gh-tool.ps1` lives. `.\gh-tool.ps1 skill list` shows where each agent skill is installed, `skill install <target>` copies the patched file, and `up --apply` or `setup.ps1 -Update` re-patches it automatically after an update.

---

## Can I expand it?

Yes. The tool is modular and designed to grow.

- **Add a new shortcut/verb:** create a new numbered module in `gh-tool\`, for example `25-my-feature.ps1`, register a quick action with `Register-QuickAction`, and add a shortcut with `Register-ShortcutEntry`. Then rebuild the bundled script with `.\build-single-file.ps1 -OutputPath .\gh-tool.ps1`.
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
