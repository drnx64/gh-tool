# gh-tool commands

Short verbs for `gh-tool.ps1`. Type the verb, then plain words (no quotes needed).

```
.\gh-tool.ps1 sh fix login bug
g sh fix login bug          <- same thing, after you install the g launcher
```

Install the `g` launcher once: `.\gh-tool.ps1 ins` (the tool also offers it the first time you run it).
Open a new PowerShell window afterwards. Use `g h` any time to see the cheat sheet.

Legend: `<x>` required, `[x]` optional. `[number]` defaults to the pull request of the current branch.

Global flags after any verb: `--dry-run`, `--yes`, `--json`, `--compact`, `--cache-ttl <seconds>`, `--account <id>`, `--branch <name>`, `--draft`, `--timeout <seconds>`. `h <verb>` shows examples and scopes.

---

## Everyday (start here)

| Command | What it does |
|---|---|
| `c fix typo` | Stage everything, run the mandatory versioned `vc` commit, push the current branch. |
| `sh add search box` | Everything at once: new branch (if you are on main), versioned `vc` commit, push, open a pull request, turn on auto-merge. |
| `st` | Status: branch, changes, ahead/behind, open pull requests. |
| `lo 5` | Last 5 commits. |
| `df` | What changed (add `--staged` or `--stat`). |
| `mg` | Merge the pull request, delete its branch, go back to main and update it. |
| `un` | Undo the last commit, keep your changes staged. |

---

## Ship and commit

| Command | What it does |
|---|---|
| `sh [subject] [section: item; ...]` | Stage all, run the mandatory versioned `vc` commit, push, open a PR, arm auto-merge. Branches off main for you. |
| `c [subject] [section: item; ...]` | Stage all, run the mandatory versioned `vc` commit, push the current branch. |
| `cm [subject] [section: item; ...]` | Stage all, run the mandatory versioned `vc` commit locally. No push. |
| `push [--force]` / `ps` | Push the current branch without committing or opening a pull request. Sets the upstream when missing; `--force` uses force-with-lease. |
| `am [message]` | Fold all changes into the last commit and force-push safely (with lease). Any body must obey the vc template. |
| `pr [title]` | Push the current branch and open a pull request. |
| `tg <tag>` | Create and push an annotated tag. |
| `rel <tag>` | Tag, push, and publish a GitHub release with generated notes. |
| `vc <subject> [section: item; ...]` | Versioned single commit: short, plain title from the subject; details in body sections; point-based auto `vX.Y.Z[letter]` (minor at 100 accumulated points; whole points bump numeric Z; fractional part 0.01-0.99 maps to letters `a`-`g`: `a` .01-.14, `b` .15-.28, `c` .29-.42, `d` .43-.56, `e` .57-.70, `f` .71-.85, `g` .86-.99, so `.50 -> d`, `.63 -> e`, `6.38 -> Z bump + c`), lowercase body (`vX.Y.Z[letter]` + populated sections), matching `CHANGELOG.md` entry (`## [ vX.Y.Z[letter] ]` + `**⬩ section**` blocks with the same sections, no hash, `---` separators) in the same commit; accumulated points are derived from the changelog entries (no state file), then push. Changelog updates add no points. `--no-push` keeps the commit local. `vc --explain` shows the per-entry/per-item point breakdown from `CHANGELOG.md`; `vc --recalc` (or `vc --explain-points`) recalculates and prints it without committing. Trigger a hotfix letter with `hotfix: ...` or a `hotfix:` section. |

**Mandatory versioned commit template:** `c`, `cm`, and `sh` all run the versioned `vc` workflow, and every commit body must obey the `vc` template (conventional title, `vX.Y.Z[letter]` line, optional lowercase sections). The tool rejects plain commit bodies that omit the template. The commit type (feat, fix, docs...) is guessed from your words and the changed files: `sh fix login bug` becomes `fix: login bug` plus a `vX.Y.Z[letter]` body and matching changelog entry in the same commit.

## Look around (read-only)

| Command | What it does |
|---|---|
| `st` | Branch, working tree, ahead/behind, open PRs. |
| `lo [count] [text]` | Recent commits. A number sets the count, words filter the messages. |
| `df [paths] [--staged] [--stat]` | Working-tree diff. Also `--between main`. |
| `sy` | Fetch everything and fast-forward the current branch. |
| `cf [abort]` | Show merge/rebase state and conflicted files. `abort` backs out. |

## Branches

| Command | What it does |
|---|---|
| `br <name>` | Switch to a branch, creating it if missing. Several words join with `-` (`br add login page` = `add-login-page`). |
| `br -` | Go back to the previous branch. |
| `ck <ref>` | Check out a branch, tag, or commit. Never creates one. |
| `bl` | List local branches with last commit and upstream state. |
| `bd <name>` | Delete a branch locally and on the remote. Asks first. |
| `cl` | Delete local branches that are merged or whose remote is gone. |
| `gw [add <branch> [--from <ref>]\|remove <branch\|path> [--force]\|prune\|list]` | Git worktrees. `gw add <branch>` (or just `gw <branch>`) creates a worktree at `<repo-parent>\<repo>-worktrees\<branch>`, creating the branch from `--from` (default HEAD) if needed. `gw` lists them, `gw remove` deletes one (dirty worktrees need `--force`), `gw prune` clears stale records. |

## History and undo

| Command | What it does |
|---|---|
| `un [count]` | Undo the last commit(s), keeping changes staged. Warns if already pushed. |
| `rv <commit>` | Revert a commit and push the revert. |
| `ss [message]` | Stash everything, including untracked files. |
| `sp` | Pop the latest stash. |
| `sl` | List stashes. |
| `pl` | Pull with rebase and autostash. |
| `rb [base]` | Fetch and rebase onto the default (or given) branch. |
| `us <paths>` | Unstage paths, keep the edits. |
| `rs <paths>` | Throw away changes to paths. Asks first. |

## Pull requests

| Command | What it does |
|---|---|
| `pv [number]` | Pull request status with checks. |
| `wt [number]` | Wait for the pull request checks to finish. |
| `ub [number]` | Merge the base branch into the pull request branch. |
| `bs <base> <number>` | Re-target a pull request onto another base branch. |
| `mg [number] [--squash\|--rebase]` | Merge it, delete its branch (unless `--keep`), return to main. |
| `co [number] <text>` | Comment on a pull request or issue. |
| `cx [number]` | Close a pull request or issue. |
| `ro [number]` | Reopen a pull request or issue. |
| `lb [number] <labels>` | Add labels (comma or space separated). |
| `rr [number] <users>` | Request reviewers. |

## Issues and CI

| Command | What it does |
|---|---|
| `is <title>` | Create an issue (`--issue-body` for details). |
| `il` | List open issues. |
| `wf` | Recent workflow runs for this branch. |
| `rn` | Re-run the failed jobs of the latest run on this branch. |

## Repositories

| Command | What it does |
|---|---|
| `in [name] [template]` | Create a repo: `git init`, GitHub repo, origin, first commit, push. Private by default, `--public` for public. Run `in` with no name for a short wizard (name, description, visibility, ignore templates); `--yes` skips the prompts. |
| `cn <owner/repo> [folder]` | Clone using the selected account. |
| `fk [owner/repo]` | Fork a repository (defaults to this one). |
| `rp [count]` | List your repositories, most recently updated first. |
| `rd <owner/repo>` | Delete a GitHub repository. You must type its name to confirm. |
| `vs <public\|private>` | Change this repository's visibility. |
| `gi <files> [--public]` | Share files as a gist (secret unless `--public`). |
| `pg` | Turn on GitHub Pages for the default branch and print the URL. |

## Files and safety

| Command | What it does |
|---|---|
| `ig <templates>` | Add `.gitignore` rules. Templates: `base web node python dotnet java windows vscode`. |
| `lc [mit\|unlicense]` | Write a LICENSE file. |
| `sc` | Scan staged (or changed) files for tokens and keys. |
| `hk [status\|install\|remove]` | Install a pre-commit hook that runs the secret scan even when committing with plain `git`. Existing foreign hooks are backed up with `--yes`. |

## Accounts

| Command | What it does |
|---|---|
| `ac` | List accounts (never shows a token). |
| `au <id\|none>` | Use this account from now on. |
| `at <id>` | Paste and store a token (input hidden). |
| `av` | Check every token: owner, scopes, expiry. |
| `aa <id>` | Add an account. |
| `ar <id>` | Remove an account and its token. |
| `an <old> <new>` | Rename an account, keeping its token. |
| `ap [id\|none]` | Pin an account to this repository. No id shows the pin. |
| `ae` | Encrypt stored tokens with Windows DPAPI. |
| `ab [backup\|restore] [path]` | Create or restore a password-encrypted backup of all accounts (default `gh-accounts.backup.json`). |

Which account is used, in order: `--account` for this run, the account pinned to the repo (`ap`), the account whose `id` or `login` matches the remote repository owner, then the active account (`au`), then a `GITHUB_TOKEN` from `.env` or the environment. If the owner matches no account, gh-tool keeps the active account and warns how to pass `--account` or pin with `ap`.

## Tool

| Command | What it does |
|---|---|
| `cfg [key] [value]` | Show or change settings: `mergeMethod` (merge, squash, rebase), `protectedBranches`. |
| `ver` | Tool version, file locations, PowerShell and Git versions. |
| `ins [remove\|show]` | Install, remove, or show the `g` launcher and tab completion. |
| `h [verb]` | Cheat sheet, or details for one verb. |
| `dr` | Health check of the tool, git, accounts, PAT storage, API, launcher and the current repository. |
| `up [url] [--apply]` | Check for a newer version (`cfg updateUrl`, https only). `--apply` downloads and replaces the tool files, keeping accounts, settings and undo history, and re-patches `SKILL.md`. The tool also checks automatically on the first use each calendar day (once per day; `up` always checks) and asks `Update now? [Y/n]` before updating. |
| `skill [list\|install\|path] [target]` | List agent skill locations, install the patched `SKILL.md` for `opencode`, `claude`, `codex`, or `all`, or print a skill path. |

`help`, `--help` and `-h` also open the cheat sheet. Running the tool with no arguments shows it and opens a small `g` prompt.

---

## Extra flags (work with any command)

| Flag | What it does |
|---|---|
| `--dry-run` | Show everything it would do, change nothing. Use it when unsure. |
| `--yes` | Skip confirmation on destructive actions. |
| `--account <id>` | Use that account for this run only. |
| `--branch <name>` | Target branch. |
| `--draft` | Open the pull request as a draft (no auto-merge). |
| `--no-push` | Commit but do not push. |
| `--keep` | With `mg`, keep the branch. |
| `--squash`, `--rebase`, `--merge` | Merge method. |
| `--public` | With `in` or `gi`, make it public. |
| `--allow-secrets` | Commit even if the secret scan complains (only for fake values). |
| `--auto-branch`, `--auto-type`, `--auto-message` | Let the tool pick the branch name, commit type, or message. |

## Safety built in

- **Secret scan:** every commit is checked for tokens and keys, and blocked if one looks real.
- **Asks before destroying:** `rs`, `bd`, `rd`, and force-pushing main/master/develop/dev need `--yes` or a typed confirmation.
- **No token needed** for commands that stay on your computer (`lo`, `df`, `bl`, `sc`, `br`, `cm`, `un`, `ss`, `us`, `rs`, ...).
- Tokens are encrypted on Windows, never printed, and never written to git config.

## Recipes

| I want to... | Type |
|---|---|
| Save my work and push it | `c what I changed` |
| Ship a feature as a pull request | `sh add dashboard page` |
| Same, but as a draft | `sh add dashboard page --draft` |
| Commit without pushing | `cm wip parser` |
| Merge the pull request when green | `wt` then `mg` |
| Undo my last commit | `un` |
| Throw away changes to a file | `rs index.html` |
| Start a new repo from this folder | `in` (wizard) or `in my-project node` |
| Act as my other account once | `c fix typo --account drnx64` |
| Preview without changing anything | add `--dry-run` |

## Old long commands still work

The long flags (`--message`, `--all`, `--pr`, `-Message`, `-Status` ...) are kept so old habits and notes keep working. You do not need them.

---

## Added in 2.6.0

- CI runs the offline tests on Linux, macOS, Windows PowerShell 7, and Windows PowerShell 5.1, and checks the single-file bundle and ASCII-only `setup.ps1`.
- Cross-platform path handling in `setup.ps1` and the test suite; `gh-accounts.backup.json` is now ignored by git.

---

## Added in 2.5.0

| Verb | What it does |
|---|---|
| `gw [list]` | List git worktrees with branch and path. |
| `gw add <branch> [--from <ref>]` (or `gw <branch>`) | Create a worktree at `<repo-parent>\<repo>-worktrees\<branch>`, creating the branch from `--from` (default `HEAD`) if it does not exist. |
| `gw remove <branch\|path> [--force]` | Remove a linked worktree. Dirty worktrees need `--force` (asks first unless `--yes`). |
| `gw prune` | Clear stale worktree records. |

---

## Added in 2.4.0

| Verb | What it does |
|---|---|
| `ab [backup\|restore] [path]` | Create a password-encrypted backup of all accounts (AES-256, PBKDF2), or restore one. Default path is `gh-accounts.backup.json`; the plain tokens never appear in the file. |
| `hk [status\|install\|remove]` | Install a pre-commit hook that runs `sc` before every commit, including commits made with plain `git`. `--dry-run` previews, `--yes` replaces a foreign hook after backing it up. |

---

## Added in 2.3.0

| Verb | What it does |
|---|---|
| `in` (no name) | Start a short new-project wizard: repository name, description, private/public, and `.gitignore` templates, with a summary to confirm. `--yes` skips the prompts. |
| `in <name> [templates]` | Still works as before for scripts and agents: no prompts, private by default, `--public` for public. |

---

## Added in 2.2.0

| Verb | What it does |
|---|---|
| `up --apply` | Download the newer release, replace the tool files, keep accounts/settings/undo history, and re-patch `SKILL.md` (installed agent copies too). `--dry-run` previews. |
| `skill [list\|install\|path] [target]` | List agent skill locations and install state, install the patched `SKILL.md` for `opencode`, `claude`, `codex`, or `all`, or print a path. |
| `setup.ps1 -Update` | Replace the files in an existing install from GitHub while keeping data files. |
| `setup.ps1 -Uninstall [-RemoveData]` | Remove tool files, the `g` launcher block, and installed skill copies. Data files are kept unless `-RemoveData` is given. |

---

## Added in 2.1.0

| Verb | What it does |
|---|---|
| `oo [list]` | Undo the tool's last action (commit, amend, branch delete, restore, rebase, pull, merge, revert, cleanup, stack). Asks first. Cannot undo a push. `oo list` shows the history. |
| `bp [major\|minor\|patch]` | Release: writes CHANGELOG.md from conventional commits, bumps package.json, commits `chore(release): vX`, pushes, tags, publishes the GitHub release. Default branch, clean tree only. |
| `pk [branches\|stashes]` | Numbered picker: switch branch or apply a stash. Needs a terminal. |
| `sk [name\|sync]` | Stacked branches: `sk` shows the stack, `sk name` adds a branch on top of the current one, `sk sync` rebases the chain. |
| `mr <verb>` | Run a read-only verb (st lo bl sy pl sc df sl) in every repo under this folder. |
| `dr` | Health check: PowerShell, git, modules, accounts, token storage, API, launcher, repo. |
| `up [url]` | Look for a newer version (setting `updateUrl`, https only). Reports only, never overwrites files. |
| `cf mine\|theirs [files]` | Resolve conflicts by keeping one side (asks first). `cf abort` backs out. |
| `sc history [count]` | Scan past commits on every branch for secrets (default 300). |

### New flags
`--skip-checks` skip pre-commit checks, `--allow-large` commit big files or node_modules, `-e` / `--edit` preview and edit PR title and body before creating.

### Per-repository settings: `.gh-tool.json`
```json
{ "mergeMethod": "squash", "protectedBranches": ["main", "release"], "maxFileMegabytes": 10, "preCommit": ["npm test"] }
```
Pre-commit commands are approved once per exact list (a cloned repo could ship any command).

### Automatic behavior
Commit messages are suggested from the diff (type, scope, verb). `mg` refuses a PR with merge conflicts or requested changes. Without the `gh` CLI, auto-merge falls back to the GitHub API.

---

## Added in 3.0.0

| Verb | What it does |
|---|---|
| `run list` | Recent workflow runs (`--branch`, `--ref`). |
| `run view <id>` | One run plus its jobs. |
| `run logs <id>` | Read the run logs (extracts the ZIP archive GitHub returns). |
| `run dispatch <workflow> [--ref <ref>] [--inputs k=v ...]` | Trigger `workflow_dispatch`; default ref is the default branch. |
| `run watch <id> [--timeout <s>]` | Poll until the run finishes; fails on non-success. |
| `run cancel <id>` / `run rerun <id> [--force]` | Cancel a run / re-run all (`--force`: only failed) jobs. |
| `checks [pr <n>\|commit <ref>\|<sha\|n>] [--watch]` | Check-runs + commit statuses for a PR, commit, or current branch. |
| `pr --checks` / `pr --watch` | First-class check shortcuts for the current PR. |
| `release <list\|view\|create\|delete> ...` | List/view/create/delete releases; create is idempotent by tag. |
| `labels <list\|create\|edit\|delete> ...` | Label CRUD; create skips an existing label. |
| `milestones <list\|view\|create\|edit\|delete> ...` | Milestone CRUD; create skips an existing title. |
| `projects <list\|view\|add\|remove> ...` | Projects v2 boards and items via GraphQL. |
| `secrets <list\|set\|delete> ... [--org <name>]` | List names only; set uses `gh secret set`; delete after `--yes`. |
| `vars <list\|view\|set\|delete> ... [--org <name>]` | Actions variables; set is upsert. |
| `search <repos\|code\|issues\|prs> <query>` | GitHub search with optional `--owner`/`--org`. |
| `api <endpoint> [--method M] [--body JSON]` | Raw GitHub REST call. |

New flags: `--json` (stable envelope `ok`/`verb`/`data`/`warnings`/`dryRun`/`suggestedNextCommand`/`fields`), `--compact` (TOON-like), `--cache-ttl <seconds>` (GET cache), `--ref`, `--inputs`, `--method`, `--body`, `--org`, `--owner`, `--color`, `--description`, `--title`, `--notes`, `--value`, `--checks`, `--prerelease`, `--due-on`, `--new-name`. Rate-limit headers warn below 10% remaining.
