---
name: "gh-tool"
description: "Use for ANY Git or GitHub operation, including commit, push, branch, switch, pull request, issue, tag, release, status, log, diff, sync, restore, undo, and choosing between the user's GitHub accounts. If the g command is installed (check with Get-Command g -ErrorAction SilentlyContinue), prefer g; otherwise use the user's gh-tool.ps1 at C:\\Users\\ADMIN\\Projects\\.opencode\\gh-tool\\gh-tool.ps1. Run the cheat sheet (h) before first use. Never run raw git commit or git push for anything the script covers."
---

# gh-tool: the user's Git and GitHub workflow

The user always uses `gh-tool.ps1` for Git and GitHub work and has asked that every agent do the same. This skill has three parts: how to use the script (Part 1), the complete shortcut reference (Part 2), and the Git policy that applies around it (Part 3).

The script has two ways to be driven, and both work:

- **Short verbs (preferred):** `sh fix login bug`, `c tweak copy`, `st`, `lo 5`. One or two or three letters, then plain words with no quotes.
- **Long options (original style):** `-m "fix: login bug" -a --pr`, `--status`, `--log --count 5`. Everything that worked before still works unchanged.

If the script and this skill disagree, trust the script (see its `h` cheat sheet and the help block at the top of the file).

**MANDATORY VERSIONED COMMIT TEMPLATE:** Every agent MUST read and use the `vc` versioned commit template in Part 3.2 for every commit, unless the user explicitly requests another template. `c`, `cm`, and `sh` all run the versioned `vc` workflow, and the script rejects any commit body that does not obey the template (conventional title + `vX.Y.Z[letter]` line + lowercase sections).

---

## Part 1: Using gh-tool.ps1 (mandatory workflow)

**Location:** `C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1` (version 3.0.0 or newer, modular)

**Folder layout** (everything shares one root, `C:\Users\ADMIN\Projects\.opencode\gh-tool\`):

- `gh-tool.ps1`: the entry file. Always call this one, never a module. It holds the help block, the parameters, and the module loader.
- `gh-tool\` (inside that root): the numbered modules `01-…` to `29-…`. They must stay next to `gh-tool.ps1`. A missing module stops the script with a clear error.
- `gh-accounts.json`, `gh-tool.state.json`, `gh-tool.journal.json`: created by the tool in the same root. They hold PATs, settings and undo history. Never read, print or commit them.
- Optional: `build-single-file.ps1` (bundles everything into one script) and `tests\Invoke-GhToolTests.ps1` (offline tests).

Use it for staging, committing, pushing, branching, pull requests, issues, tags, releases, workflow runs, checks, labels, milestones, Projects v2, secrets/variables, search, raw API, status, log, diff, sync, stash, rebase, merge, repository creation, and account selection. Do not run raw `git add`, `git commit`, `git push`, `git tag`, `gh pr create`, `gh run`, `gh release`, `gh secret`, `gh variable`, or similar mutating commands for anything the script covers.

### 1. First run: what to do once per session and once per machine

**Every session, before the first Git or GitHub operation:**

1. Run the cheat sheet: `& "C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1" h`. It lists every verb, its arguments, and what it does. `h <verb>` shows details for one verb.
2. Read the help block at the top of the script (`.SYNOPSIS` through `.NOTES`) and the `.PARAMETER` entries. They are the source of truth for flags, defaults, and examples. Read it with your file-reading tool. Do not rely on memory of an earlier session.
3. Check the version in `.NOTES`. If it is different from what you last read, or the file changed since, re-read the top of the file and re-run `h`.
4. Run `st` (or `--status`) inside the target repository to see the branch, working tree, ahead/behind, remote owner, account, and open PRs.

**Health check:** if anything behaves oddly (missing token, wrong account, launcher, git too old), run `dr`. It checks PowerShell, git, modules, accounts, PAT storage, the GitHub API, the launcher and the current repository, and prints what to fix.

**Deeper reading (only when needed):** the entry file is short and only has the help. The code is in the `gh-tool\` modules folder. If a call is rejected, a flag combination is unclear, or you need to know exactly what a step does, search the modules folder and read only that function. Module map: `04-shortcuts` (verbs, help), `05-run-and-validation`, `06-accounts`, `08-workflow-steps` (commit, push, PR, tag), `09-inspect`, `10-review` (PR status, checks, watch), `11-status-and-report` (summary, structured output hook), `12-git-and-api` (API, retries, cache, rate-limit headers), `13-support-safety` (state, secret scan), `14`/`15` (quick actions and handlers), `16-repo-config`, `17-undo-journal`, `18-release-bump`, `19-picker-stack-multirepo`, `20-commit-and-pr-helpers`, `21-doctor-and-update`, `22-register-extra-verbs`, `23-versioned-commit` (`vc` versioned commit template and changelog), `24-skill` (`skill` list/install/path), `25-init-wizard` (`in` prompts), `26-accounts-backup` (`ab`), `27-hooks` (`hk`), `28-worktrees` (`gw`), `29-platform` (`run`, `checks`, `release`, `labels`, `milestones`, `projects`, `secrets`, `vars`, `search`, `api`, JSON/compact output). Usual places: the validation functions (`Get-OptionViolations`, `Get-InspectViolations`, `Get-ReviewViolations`, `Get-AccountViolations`, `Get-QuickViolations`), `Test-ShouldPushBranch` (decides whether a push happens), and the `$SHORTCUTS` table (what each verb maps to). Do not guess. Read the relevant module in full when behavior is still unclear after that.

**First run of the tool itself (the `g` launcher offer):**

- The first time the script runs in an interactive PowerShell window, it asks once whether to install a short `g` command into the user's PowerShell profile. That is a question for the human. It is silent in non-interactive runs, so an agent will normally never see it.
- Agents must not run `ins` (it edits the user's PowerShell profile) unless the user asks. `ins show` is read-only and safe. `ins remove` removes the launcher.
- `g` is a profile function. It does not exist in `powershell -NoProfile` or `pwsh -NoProfile`, so check first and fall back to the full script path when it is missing.
- If the user says the offer appeared and they said no, they can install later with `.\gh-tool.ps1 ins`.

### 2. How to invoke it (every time)

**Prefer `g` when it is installed.** If the `g` command exists in the current PowerShell session, use `g <verb> [args]` instead of typing the whole script path. It is shorter, easier, and keeps the commands readable.

How to check whether `g` is installed in the current session:

```powershell
Get-Command g -ErrorAction SilentlyContinue
```

- If it prints a `Function` named `g`, the launcher is installed and active: use `g st`, `g c fix login redirect`, `g h run`, and so on.
- If it prints nothing, `g` is not available in that shell (for example, `pwsh -NoProfile` / `powershell -NoProfile` skips the profile). Check once in a normal profile shell; otherwise run the script by its full path below.
- `Test-Path Function:g` returning `True` is another quick check, but `Get-Command g -ErrorAction SilentlyContinue` is the portable way to confirm the command exists.

- Run it from inside the target repository. It finds the repository from the current directory, so change into the project root first.
- If `g` is available: `g <verb or parameters>` (preferred). If `g` is not available, use the full script path: `& "C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1" <verb or parameters>`. From another shell: `powershell -NoProfile -File "C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1" <verb or parameters>`. If the execution policy refuses to load the file, add `-ExecutionPolicy Bypass`.
- Words after a verb need no quotes: `sh fix login redirect` becomes the commit subject `fix: login redirect` (the type is inferred and a redundant leading word is dropped). Quote text only when a shell would otherwise split or interpret it.
- Verbs are unique, so there is never ambiguity between two commands. The first word decides: if it is a verb, shortcut mode applies, otherwise the long-option parser does.
- Any verb accepts the global flags in section 4. Put them after the words.
- Preview first when unsure: add `--dry-run`. It prints every git command and API request without changing anything.
- If the script relaunches itself in a new elevated window (a UAC prompt), stop and tell the user. You cannot see that window.
- Agents run without a keyboard, so anything that needs a prompt (a hidden PAT entry, a typed confirmation) cannot be answered. Use `--yes` only where Part 1 section 6 allows it, and never run `at`.

### 3. Always do this (every Git task)

1. `st` and `df` (or `df --stat`) to see what is changed and what is not yours. See Part 3.5.
2. If the working tree contains changes unrelated to your task, do not use `sh`, `c`, `cm` or `-a`. Stage only your files with `--paths a b c` and commit those.
3. Pick the right verb: `c` for a normal commit and push to the current branch, `cm` for a local-only commit, `pr` or `sh` to open a pull request (see section 6 for which need approval).
4. Run with `--dry-run` first when the situation is new or unclear, then for real.
5. Read the Execution Summary: `SUCCESS` is done, `COMPLETED WITH WARNINGS` means a step was skipped or warned, `FAILED` carries an error and a hint. Report warnings and failures. Do not retry blindly.
6. Verify: `lo 1` (or `--log --count 1`) and `st`. Then report the commit hash, branch, account, any links the script printed, and the exact call you made (never with secrets).

### 4. Global flags (work with any verb)

| Flag | Effect |
|---|---|
| `--dry-run` | Print everything (exact git, REST, or CLI call), change nothing. Safe on every verb. |
| `--yes` (`-y`) | Confirm destructive actions without prompting. Needs the user's approval (section 6). |
| `--json` | Emit one stable JSON envelope on stdout: `ok`, `verb`, `data`, `warnings`, `dryRun`, `suggestedNextCommand`, `fields`; failures set `error.message`/`error.hint`. Existing logs are suppressed. |
| `--compact` | TOON-like compact line output for agents instead of JSON. |
| `--cache-ttl <seconds>` | Optional read-only GET cache in `gh-tool.cache.json` (keyed by endpoint + hashed token, max 100 entries). Never used for mutations or dry runs. |
| `--timeout <seconds>` | Watch timeout for `run watch`, `checks --watch`, `pr --watch`. |
| `--ref <ref>` | Workflow ref or commit ref for `run dispatch`, `run list`, `checks`. |
| `--inputs key=value` | Repeatable workflow dispatch inputs. |
| `--method <verb>` / `--body <json>` | HTTP method/body for raw `api`. |
| `--org <name>` / `--owner <login>` | Organisation or user scope for secrets/vars/projects/search. |
| `--title`, `--notes`, `--description`, `--color`, `--value`, `--checks`, `--prerelease`, `--due-on`, `--new-name` | Verb-specific fields for releases, labels, milestones, secrets, variables, checks, PRs. |
| `--account <id>` | Act as that account for this run only. |
| `--branch <name>` | Target branch. |
| `--draft` | Open the PR as a draft. Drops auto-merge. |
| `--allow-secrets` | Commit even if the secret scan flags something. Needs the user's approval. |
| `--auto-branch` | When on the default branch, create a branch named from the message first. |
| `--auto-type` | Infer the conventional commit type from the message and changed paths. |
| `--auto-message` | Write the commit message from the changed files when none is given. |
| `--no-push` | Commit locally, skip the push. Cannot be combined with `--pr` or `--force`. |
| `--keep` | With `mg`, keep the PR branch instead of deleting it. |
| `--squash` / `--rebase` / `--merge` / `--merge-method <m>` | Merge method. Default comes from `cfg` (`mergeMethod`, initially `merge`). |
| `--public` | With `in` or `gi`, make it public. Private or secret is the default. |
| `-v` | Verbose log. |
| `--skip-checks` | Skip the `preCommit` commands from the repository's `.gh-tool.json`. Needs the user's approval. |
| `--allow-large` | Commit files over the size limit (default 5 MB) or files inside `node_modules`, `.venv` and similar. Needs the user's approval. |
| `-e` / `--edit` | Preview and edit the PR title and body before the PR is created. Needs a keyboard, so agents do not use it. |

### 5. Behaviors you must account for

- **`sh` and `c` push.** `c`, `sh`, `push`, `ps`, `pr`, `am`, `-m`, `-a`, `-b`, `-f`, and `--pr` all reach the push step. For a commit that stays local, use `cm` or add `--no-push`.
- **`sh` is the biggest hammer:** it stages everything, commits, pushes, opens a PR, and arms auto-merge, branching off main for you if you are on it. Auto-merge lands code on the default branch, so use `sh` only with the user's approval, or use `sh --draft` (no auto-merge), or do it in steps with `c` then `pr`.
- `-a` and all-staging verbs run `git add -A`, excluding every `.env` file and any path matched by `.gh-toolignore` at the repository root. An explicit `--paths` stages a file even if `.gh-toolignore` lists it.
- With nothing staged, the commit step is skipped with a warning.
- **Secret scan:** every commit scans the staged diff for tokens and keys (and path rules such as key files). A hit blocks the commit with the file and line. Do not bypass with `--allow-secrets` yourself. Unstage the file (`us <file>`), remove the secret, and tell the user. Any real token that was exposed must be rotated by the user.
- **Destructive actions ask first:** `rs` (discard changes), force-pushing a protected branch (default: main, master, develop, dev; change with `cfg protectedBranches`), `bd` (delete branch), `rd` (delete repository, asks the user to type its name). Without `--yes` and without a keyboard they fail with `Confirmation needed`. That failure is correct: ask the user.
- `pr` and `--pr` are refused from the default branch. Use `br <name>` first, or `--branch <name>`.
- `-f` / `--force` means `--force-with-lease`. `--amend` of an already pushed commit needs `-f` to push. `am` folds changes into the last commit and force-pushes with lease.
- `--auto-merge` needs `--pr`, cannot be combined with `--draft`, and needs the `gh` CLI.
- `--tag` creates and pushes an annotated tag (`tg <tag>`). `--release` needs `--tag` (`rel <tag>` does both and generates notes). `--issue` needs `--issue-title` (`is <title>` does it).
- Inspection, review, account, and quick actions run alone, one action per call. Mixing them with commit flags is rejected.
- **Tokens:** verbs that stay on this computer (`lo`, `df`, `bl`, `sc`, `br`, `ck`, `cm`, `un`, `ss`, `sp`, `sl`, `us`, `rs`, `ig`, `lc` and similar) need no token and no GitHub remote. Verbs that call GitHub need a PAT from an account, `.env`, or the environment.
- **Default-branch detection** is cached for 7 days per repository in `gh-tool.state.json`. API reads retry with backoff on network errors, rate limits, and 5xx responses.
- **Smart commit messages:** with `--auto-message` the script writes the message from the diff (type, scope and verb), for example `chore: update 2 files`. Always check it and pass a real conventional message for anything meaningful.
- **Large-file guard:** staged files over the limit, and anything in `node_modules`, `.venv`, `__pycache__`, `bin/Debug`, `obj` and similar, block the commit. Fix it with `ig node` or `us <path>`. Do not use `--allow-large` yourself.
- **Per-repository settings:** a `.gh-tool.json` at the repository root may set `mergeMethod`, `protectedBranches`, `maxFileMegabytes` and `preCommit` (a list of commands run before every commit, for example tests or lint). It wins over the global `cfg` values. The `preCommit` commands run on this computer, so the script asks the user to approve each exact list once. Never approve it for the user with `--yes`, and do not edit `preCommit` unless the user asked.
- **Undo journal:** before risky actions (`un`, `bd`, `cl`, `rb`, `pl`, `rv`, `mg`, `am`, `rs`, `sk`) the script records branch positions and a safety stash. `oo` reverses the last one. It never undoes a push or anything done on GitHub.
- **Merge guards:** `mg` refuses a pull request that has merge conflicts or requested changes, and tells you why. Fix that first (`ub`, `cf`) instead of forcing it.
- **Auto-merge without the `gh` CLI:** the script falls back to the GitHub API. If that fails it warns and the PR is still created.
- **Needs a keyboard:** `pk` (picker) and `--edit` cannot run without a terminal. Use `br`, `ck`, `sp` instead.

### 6. Authorization

- **Covered by the standing instruction (no need to ask each time):** every read-only look (`st`, `lo`, `df`, `bl`, `sl`, `cf`, `sc`, `pv`, `wf`, `il`, `rp`, `ver`, `cfg` with no value, `h`, `dr`, `oo list`, `mr`, `sk` with no name, `up`, `run list/view/logs`, `checks`, `pr --checks`, `release list/view`, `labels list`, `milestones list/view`, `projects list/view`, `secrets list`, `vars list/view`, `search`, `api` GET), staging the files for your task, committing, and pushing without force to the current or a new branch, after you reviewed status and diff. That is `c`, `cm`, `br`, `ck`, `ss`, `sp`, `us`, `sy`, `pl`.
- **Use only when the user's request calls for it:** `pr`, `pr --watch`, `--draft`, `is` (issue), `tg`, `rel`, `co`, `lb`, `rr`, `ub`, `bs`, `cx`, `ro`, `in`, `cn`, `fk`, `gi`, `ig`, `lc`, `wt`, `rn`, `rb`, `rv`, `un`, `oo`, `sk <name>`, `sk sync`, `cf mine|theirs`, `skill install`, `release`, `labels`, `milestones`, `projects`, `vars set/delete`. `secrets set` uses the PAT/gh CLI and should only run on explicit request; never echo the value.
- **Needs explicit approval each time:** `sh` (arms auto-merge), `mg` (merges and deletes the branch), `--auto-merge`, `-f` / `--force`, `am`, `rs` and any `--yes`, `bd`, `cl`, `rd`, `vs` (changes visibility), `pg`, `--allow-secrets`, `--allow-large`, `--skip-checks`, `bp` (pushes, tags and publishes a release), `up --apply`, `setup.ps1 -Update`, `setup.ps1 -Uninstall`, `--amend` of a pushed commit, and anything else listed under Part 3.5. The script's own confirmation does not replace the user's approval.
- **Never, unless the user asks:** `at` (prompts for a PAT), `ar`, `an`, `au`, `aa`, `ae`, `ab`, `ap` (changes which identity acts), `ins`, `hk install`, `hk remove`, `gw remove`, `gw remove --force`, `cfg <key> <value>`.

### 7. Accounts and secrets

- Two GitHub accounts are configured: `chqrlzz-dev` and `drnx64`. Select one with `--account <id>`. Use the account the user names or the one that owns the repository. `st` shows the remote owner and the account row. If it is unclear, run `ac` (it never prints a PAT) and ask the user. Never guess, because a wrong identity pushes and authors as the wrong person.
- **Account choice order:** `--account` for this run, then the account pinned to this repository (`ap`), then the account whose `id` or `login` matches the repository owner, then the active account (`au`), then a legacy `GITHUB_TOKEN` from `.env` or the environment. gh-tool auto-selects the owner-matched account; if the owner matches none, it keeps the active account and warns. `ap` with no id shows the pin.
- `av` checks every PAT: owner, scopes, and expiry. A stored login that does not match its PAT is corrected and reported.
- On Windows the PATs in `gh-accounts.json` are encrypted with DPAPI (after `ae`, or when saved by a current version). They only decrypt for the same Windows user on the same machine. A locked PAT shows as `PAT locked` in `ac`.
- Never open, print, copy, or commit `gh-accounts.json`, `gh-tool.state.json`, `gh-tool.journal.json`, or any `.env` token, and never paste a token into a command. These files do not belong inside a project repository.

### 8. Verify and report

- Read the Execution Summary. Report `COMPLETED WITH WARNINGS` and `FAILED` outcomes with their hint.
- After a commit or push, confirm with `lo 1` and `st`, then report the commit hash, branch, account, and links.
- Include the call you made (never with secrets) in your final report to the user.

### 9. When the script cannot do it

- If the script is missing, unreadable, or fails to run, show the exact error and ask. Do not silently fall back to raw `git commit` or `git push`.
- Stash, rebase, merge, revert, init, clone, fork, tags, branch deletion, and pull are now covered by verbs (Part 2). Still outside the script: cherry-pick, deleting a tag, adding a remote, bisect, submodules. Say so and propose the raw command. Read-only raw Git (`status`, `diff`, `log`) needs no approval. Ask before any mutating raw command.

---

## Part 2: Shortcut reference

Call pattern: `& "C:\Users\ADMIN\Projects\.opencode\gh-tool\gh-tool.ps1" <verb> <words...> [flags]`. `[x]` is optional, `<x>` is required. `[number]` defaults to the pull request whose branch is the current branch.

### Ship and commit

| Verb | What it does |
|---|---|
| `sh [subject] [section: item; ...]` | Stage all, run the mandatory versioned `vc` commit, push, open a PR, arm auto-merge. Branches off main for you. Needs approval. |
| `c [subject] [section: item; ...]` | Stage all, run the mandatory versioned `vc` commit, push the current branch. |
| `cm [subject] [section: item; ...]` | Stage all, run the mandatory versioned `vc` commit locally, no push. |
| `am [message]` | Fold all changes into the last commit and force-push with lease. Needs approval. |
| `push [--force]` / `ps [--force]` | Push the current branch without committing or opening a pull request. Sets upstream when missing; `--force` uses force-with-lease. |
| `pr [title]` | Push the current branch and open a pull request. |
| `tg <tag>` | Create and push an annotated tag. |
| `rel <tag>` | Tag, push, and publish a GitHub release with generated notes. |
| `vc <subject> [section: item; ...]` | Versioned single commit: keep the subject short, plain, and straight to the point (it becomes the title); details go in sections, which go in the body and the matching `CHANGELOG.md` entry (`## [ vX.Y.Z[letter] ]` + `**⬩ section**` blocks, no hash, `---` separators). Auto version, lowercase template body, accumulated points derived from the changelog entries (no separate state file), then push. `--no-push` keeps the commit local. `vc --explain` prints the point breakdown from `CHANGELOG.md`; `vc --recalc` / `--explain-points` recalculates and prints it without committing. |

### Look around (read-only)

| Verb | What it does |
|---|---|
| `st` | Branch, working tree, ahead/behind, open PRs. |
| `lo [count] [text]` | Recent commits. A number sets the count, words filter messages. |
| `df [paths] [--staged] [--stat]` | Working tree diff. Also `--between main`. |
| `sy` | Fetch everything and fast-forward the current branch. |
| `cf [abort\|mine\|theirs [files]]` | Show merge/rebase state and conflicted files. `abort` backs out. `mine` or `theirs` keeps that side for the conflicted files (all, or the ones named) and marks them resolved. Asks first. |
| `mr <verb>` | Run a read-only verb (`st`, `lo`, `bl`, `sy`, `pl`, `sc`, `df`, `sl`) in every repository under the current folder. Failures are listed at the end. |

### Branches

| Verb | What it does |
|---|---|
| `br <name>` | Switch to a branch, creating it if missing. Several words join with `-`. `br -` goes back. |
| `ck <ref>` | Check out a branch, tag, or commit. Never creates. |
| `bl` | List local branches with last commit and upstream state. |
| `bd <name>` | Delete a branch locally and on the remote. Asks first. |
| `cl` | Delete local branches that are merged or whose upstream is gone. |
| `gw [add <branch> [--from <ref>] \| remove <branch\|path> [--force] \| prune \| list]` | Worktrees for parallel branches, stored at `<repo-parent>\<repo>-worktrees\<branch>` by default. `gw` lists them; `gw <branch>` adds one; `gw remove` refuses dirty worktrees unless `--force`. |

### History and undo

| Verb | What it does |
|---|---|
| `un [count]` | Undo the last commit(s), keeping the changes staged. Warns if already pushed. |
| `rv <commit>` | Revert a commit and push the revert. |
| `ss [message]` | Stash everything, untracked files included. |
| `sp` | Pop the latest stash. |
| `sl` | List stashes. |
| `pl` | Pull with rebase and autostash. |
| `rb [base]` | Fetch and rebase onto the default (or given) branch. |
| `us <paths>` | Unstage paths, keeping the edits. |
| `rs <paths>` | Throw away changes to paths. Asks first. |

### Pull requests

| Verb | What it does |
|---|---|
| `pv [number]` | Pull request status with checks. |
| `wt [number]` | Wait for the pull request checks to finish. |
| `ub [number]` | Merge the base branch into the pull request branch. |
| `bs <base> <number>` | Re-target a pull request onto another base branch. |
| `mg [number] [--squash\|--rebase]` | Merge the PR, delete its branch (unless `--keep`), return to main and update it. Needs approval. |
| `co [number] <text>` | Comment on a pull request or issue. |
| `cx [number]` | Close a pull request or issue. |
| `ro [number]` | Reopen a pull request or issue. |
| `lb [number] <labels>` | Add labels (comma or space separated). |
| `rr [number] <users>` | Request reviewers on a pull request. |

### Issues and CI

| Verb | What it does |
|---|---|
| `is <title>` | Create an issue (`--issue-body` for details). |
| `il` | List open issues. |
| `wf` | Recent workflow runs for this branch. |
| `rn` | Re-run the failed jobs of the latest run on this branch. |

### Repositories

| Verb | What it does |
|---|---|
| `in [name] [template]` | `git init` + GitHub repo + origin + first commit + push. `--public` for public (private by default). Run `in` alone for a short wizard (name, description, visibility, ignore templates); `--yes` skips the prompts. |
| `cn <owner/repo> [folder]` | Clone with the selected account. |
| `fk [owner/repo]` | Fork a repository (defaults to this one). |
| `rp [count]` | List your repositories, most recently updated first. |
| `rd <owner/repo>` | Delete a GitHub repository. Asks the user to type its name. Needs approval. |
| `vs <public\|private>` | Change this repository's visibility. Needs approval. |
| `gi <files> [--public]` | Share files as a gist (secret unless `--public`). |
| `pg` | Turn on GitHub Pages for the default branch and print the URL. |

### Undo, release, stacks, picker

| Verb | What it does |
|---|---|
| `oo [list]` | Undo the tool's last action: moves the branch back, restores deleted branches and discarded changes (from the safety stash). Asks first. `oo list` shows the history. Cannot undo a push. |
| `bp [major\|minor\|patch]` | Release bump (default `patch`): writes `CHANGELOG.md` from conventional commits since the last tag, sets `package.json` version, commits `chore(release): vX`, pushes, tags, publishes the GitHub release. Default branch and clean tree only. Needs approval. Use `--dry-run` to see the notes first. |
| `sk [name\|sync]` | Stacked branches. `sk` shows the stack, `sk <name>` creates a branch on top of the current one, `sk sync` rebases the whole chain after a lower branch changed. |
| `pk [branches\|stashes]` | Numbered picker to switch branch or apply a stash. Terminal only. |

### Files and safety

| Verb | What it does |
|---|---|
| `ig <templates>` | Add `.gitignore` rules. Templates: base, web, node, python, dotnet, java, windows, vscode. |
| `lc [mit\|unlicense]` | Write a LICENSE file. |
| `sc [history [count]]` | Scan staged (or changed) files for tokens and keys. Read-only, run it before any commit that touches config files. `sc history` scans past commits on every branch (default 300) and masks what it finds. |
| `hk [status\|install\|remove]` | Install a pre-commit hook that runs the secret scan even when committing with plain `git`. Existing foreign hooks are backed up with `--yes`. |

### Accounts

| Verb | What it does |
|---|---|
| `ac` | List accounts (never prints a PAT). |
| `au <id\|none>` | Use this account from now on. User-only. |
| `at <id>` | Paste and store a PAT, input hidden. User-only, an agent cannot answer the prompt. |
| `av` | Check every PAT: owner, scopes, expiry. |
| `aa <id>` | Add an account. User-only. |
| `ar <id>` | Remove an account and its PAT. User-only. |
| `an <old> <new>` | Rename an account, keeping its PAT. User-only. |
| `ap [id\|none]` | Pin an account to this repository. No id shows the pin. |
| `ae` | Encrypt stored PATs with Windows DPAPI. User-only. |
| `ab [backup\|restore] [path]` | Create or restore a password-encrypted backup of all accounts (default `gh-accounts.backup.json`). User-only because it prompts for a password. |

### Tool

| Verb | What it does |
|---|---|
| `cfg [key] [value]` | Show or change settings (`mergeMethod`: merge, squash, rebase; `protectedBranches`). Changing is user-only. |
| `ver` | Tool version, script location, accounts file, settings file, PowerShell and Git versions. |
| `ins [remove\|show]` | Install, remove, or show the `g` launcher and tab completion. User-only (edits the PowerShell profile). |
| `h [verb]` | Cheat sheet, or details for one verb. |
| `dr` | Health check of the tool, git, accounts, PAT storage, API, launcher and the current repository. Read-only. Fails if a check is red. |
| `up [url] [--apply]` | Look for a newer version at the `cfg updateUrl` address (https only). Without `--apply` it only reports. `up --apply` downloads the new release, replaces the tool files, keeps `gh-accounts.json`, `gh-tool.state.json` and `gh-tool.journal.json`, and re-patches `SKILL.md`. The tool also checks on the first use each calendar day (once per day, remembered in `gh-tool.state.json`) and asks `Update now? [Y/n]` (Enter = yes) before updating; explicit `up` always checks. |
| `skill [list\|install\|path] [target]` | `list` shows OpenCode, Claude Code and Codex skill locations and whether each is installed. `install [opencode\|claude\|codex\|all]` copies the patched `SKILL.md` there. `path [target]` prints the source or target path. `list` and `path` are read-only. |

Help aliases: `help`, `--help`, `-h` all behave like `h`. `h <verb>` (or `help <verb>`) prints usage, summary, copy-ready examples, and required token scopes. Running the script with no arguments in a terminal shows the cheat sheet and opens a small `g` prompt for the human. An agent never uses it.

### Workflows and checks

| Verb | What it does |
|---|---|
| `run list [--branch <name>] [--ref <ref>]` | List recent Actions workflow runs. |
| `run view <run-id>` | Show one run with its jobs and conclusions. |
| `run logs <run-id>` | Read or extract the run logs (downloads the log archive when GitHub returns a ZIP). |
| `run dispatch <workflow> [--ref <ref>] [--inputs k=v ...]` | Trigger a `workflow_dispatch` (defaults to the default branch). |
| `run watch <run-id> [--timeout <s>]` | Poll until the run completes; fails on a non-success conclusion. |
| `run cancel <run-id>` | Cancel a run. Needs approval. |
| `run rerun <run-id> [--force]` | Re-run all jobs; `--force` re-runs only failed jobs. Needs approval. |
| `checks [pr <n>\|commit <ref>\|<sha\|n>] [--watch]` | Show check-runs and commit statuses for a PR, commit/ref, or the current branch (falls back to HEAD). `--watch` polls until done. |
| `pr --checks [number]` / `pr --watch [number]` | First-class check shortcuts for the current PR (or `--number`). `--watch` waits and fails on failed checks. |

### Releases, labels, milestones

| Verb | What it does |
|---|---|
| `release list` / `release view <tag\|id>` | List or inspect releases and their notes. |
| `release create <tag> [--title text] [--notes text] [--prerelease] [--draft]` | Create a release; idempotent when the tag already has one (`skipped`). |
| `release delete <tag\|id> --yes` | Delete a release after confirmation. |
| `labels list` / `labels create <name> [--color hex] [--description text]` | List labels or create one idempotently (existing name is skipped). |
| `labels edit <name> [--new-name text] [--color hex] [--description text]` | Update a label. |
| `labels delete <name> --yes` | Delete a label after confirmation. |
| `milestones list` / `milestones view <number>` | List milestones (`--method open\|closed` optional) or show one. |
| `milestones create <title> [--description text] [--due-on yyyy-mm-dd]` | Create a milestone idempotently by title. |
| `milestones edit <number> [--title text] [--description text] [--due-on date]` | Update a milestone. |
| `milestones delete <number> --yes` | Delete a milestone after confirmation. |

### Projects v2

| Verb | What it does |
|---|---|
| `projects list [--owner <login>\|--org <name>]` | List Projects v2 boards for the repo owner or org (GraphQL). |
| `projects view <number>` | Show a board and its first 100 items. |
| `projects add <number> <issue-url\|issue-number\|node-id>` | Add an issue/PR to a board. Idempotency is GitHub's: adding the same item returns the existing item id. |
| `projects remove <number> <item-id> --yes` | Remove an item from a board after confirmation. |

### Secrets and variables

| Verb | What it does |
|---|---|
| `secrets list [--org <name>]` | List secret **names** and timestamps only (never values). |
| `secrets set <NAME> --value <value> [--org <name>]` | Set a secret. Uses `gh secret set` for sealed-box encryption; never echo the value. Needs explicit user approval. |
| `secrets delete <NAME> --yes [--org <name>]` | Delete a secret after confirmation. |
| `vars list [--org <name>]` / `vars view <NAME> [--org <name>]` | List or read Actions variables. |
| `vars set <NAME> --value <value> [--org <name>]` | Upsert a variable (PATCH when it exists, POST otherwise). |
| `vars delete <NAME> --yes [--org <name>]` | Delete a variable after confirmation. |

### Search and raw API

| Verb | What it does |
|---|---|
| `search repos <query>` / `search code <query>` / `search issues <query>` / `search prs <query>` | GitHub search; `--owner` or `--org` adds a qualifier. |
| `api <endpoint> [--method GET\|POST\|PATCH\|PUT\|DELETE] [--body <json>]` | Raw REST call; GET uses the optional `--cache-ttl` cache, mutations honour `--dry-run`. |

### Structured output and automation

- Add `--json` for one stable stdout envelope: `ok`, `verb`, `data`, `suggestedNextCommand`, `fields` (documented data keys), optional `warnings`, `dryRun`, and on failure `error.message` / `error.hint`. Logs are suppressed so the output is parseable.
- Add `--compact` for TOON-like text lines (`key: value`, `items[2]:`, `- ...`) instead of JSON.
- `--cache-ttl <seconds>` enables a read-only GET cache (`gh-tool.cache.json`, endpoint + hashed token key, 100 entries max). Never used for mutations or dry runs.
- Rate limits are read from response headers on every API call; the tool warns once per run when remaining quota drops below 10%.
- Writes that can be repeatable are idempotent: release create by tag, label create by name, milestone create by title, variable set (PATCH existing), plus existing PR/issue detection.

### Common recipes

| Intent | Call |
|---|---|
| Commit everything and push | `c fix login redirect` (runs `vc`) |
| Commit only my files and push | `-m "<type>(<scope>): <summary>`n`nv<version>`n`nwhy:`n- <reason>" --paths src/auth.js src/session.js` (body must obey the vc template) |
| Local commit only | `cm fix login redirect` (runs `vc --no-push`) |
| New branch, commit, open PR (no auto-merge) | `br add-search` then `c add search box` then `pr add search box` |
| Full ship (with approval) | `sh add search box` |
| Same, as a draft, no auto-merge | `sh add search box --draft` |
| Conventional commit with shortcuts | `-m "add chips" -a -t f -s u` gives `feat(ui): add chips` |
| Work from a fresh main | `-b <branch> -From main -m "<msg>" -a` |
| Preview anything | add `--dry-run` |
| Wait for CI then merge (with approval) | `wt` then `mg` |
| Undo a local mistake, keep the work | `un` |
| Pull latest | `pl` (or `sy` for fast-forward only) |
| Act as the other account once | add `--account drnx64` |
| Undo my last commit/delete/restore by this tool | `oo` (list first with `oo list`) |
| Cut a release | `bp --dry-run`, show the user the notes, then `bp minor` with approval |
| Resolve a conflict keeping my side | `cf` to list, then `cf mine <files>` |
| Check the whole setup | `dr` |
| Status of every repo in a folder | `mr st` |

Type shortcuts for `-t`: `f` feat, `fx` fix, `ch` chore, `d` docs, `t` test, `rf` refactor, `pf` perf, `s` style, `b` build, `ci` ci, `rl` revert. Scope shortcuts for `-s`: `u` ui, `d` data, `p` pipeline, `lg` logic, `s` server, `b` build, `dp` deps, `tl` tooling, `ic` icons, `ci` ci. Other lowercase scopes are kept literally. Messages follow Part 3.2.

### Original long-option reference (still supported)

`-m/--message`, `-a/--all`, `-p/--paths`, `-b/--branch`, `-From`, `--pr`, `--pr-title`, `--pr-body`, `--draft`, `--auto-merge`, `--status`, `--log --count`, `--diff --stat`, `--show <ref>`, `--grep <text>`, `--check-ignore <path>`, `--sync`, `--switch`, `--checkout`, `--restore --staged --path`, `--pr-status`, `--watch --number <n> --timeout <s>`, `--base`, `--update-branch`, `--tag`, `--release`, `--issue --issue-title`, `--repo-create`, `--account`, `--accounts`. Use the verbs unless a flag has no verb.

---

## Part 3: Git policy

### 3.1 Commit policy

When developing or modifying code inside an existing Git repository (perform every commit and push through gh-tool.ps1, Part 1):

- Commit each completed, logically grouped set of AI-generated changes.
- Do not leave completed AI-generated changes uncommitted when the repository workflow permits.
- Use meaningful, descriptive commit messages.
- Keep commits logically organized and do not combine unrelated changes.
- Review changes before committing and include only intended files.
- Never include unrelated user modifications.
- Never commit secrets or sensitive files.
- Do not commit knowingly broken or incomplete work as finished.

### 3.2 Commit message format

Prefer Conventional Commits:

```
<type>(<scope>): <description>
```

| Type | Use for |
|---|---|
| `feat` | New functionality |
| `fix` | Bug fix |
| `refactor` | Restructuring without intended behavior changes |
| `perf` | Performance improvement |
| `style` | Formatting or styling changes |
| `docs` | Documentation changes |
| `test` | Test additions or modifications |
| `build` | Build system or dependency changes |
| `ci` | Continuous integration changes |
| `chore` | Maintenance tasks |

When you use a verb with plain words, the script infers the type for you, but it cannot know the scope. For anything meaningful, pass an explicit conventional message (`-m "fix(auth): ..."`) or use `-t` and `-s`.

Examples:

```
feat(auth): add persistent user authentication
fix(dashboard): resolve incorrect statistics calculation
perf(search): reduce redundant filtering operations
refactor(storage): centralize browser storage operations
style(header): improve responsive navigation layout
docs(readme): document installation and deployment
```

#### MANDATORY vc versioned commit template (agents: MUST use for every commit)

**This template is mandatory.** Read it before writing any commit message and use it for every commit, unless the user explicitly requests another template. `c`, `cm`, and `sh` run `vc` automatically, so they always produce it. The script rejects any commit body that omits the conventional title or the `vX.Y.Z[letter]` line.

```
<type>(<scope>): <short imperative summary>

v<major>.<minor>.<patch>[letter]

<lowercase sections, only populated ones, in order:>
breaking:
whats new:
bug fixes:
refactor:
perf:
ui:
deps:
why:
test:
known issues:
next:
- <item>
```

Rules for the header:

1. `<type>` from the table above, `<scope>` only when it is real (module, package, or folder that owns the change).
2. Keep the title short, plain, and straight to the point; put details in the body sections, never in the title.
3. No vague labels (`fix`, `wip`, `final fix`, `updates`), no bare file names, no trailing period.

Rules for the body:

1. The first body line is the generated version `v<major>.<minor>.<patch>[letter]`.
2. Include only the populated lowercase sections, in the canonical order above, with `- <item>` lines.
3. For `c`/`cm`/`sh`, pass details as `section: item; section: item` after the subject. For a raw `-m` message, obey the same body template.
4. Never invent a version by hand when `vc` can compute it; use `vc` (or `c` / `cm` / `sh`).

Example:

```
vc fix table widths "bug fixes: clipped 3-digit numbers; why: numbers were cut off"
```

Produces:

```
fix: table widths

v1.19.5d

bug fixes:
- clipped 3-digit numbers

why:
- numbers were cut off
```

### 3.3 Detailed commit messages

Put details in the vc sections. Multi-line messages are supported, but the body must still obey the mandatory versioned template.

### 3.4 Versioning

Use semantic versioning when the project maintains releases: `MAJOR.MINOR.PATCH` with optional lowercase hotfix letter (`MAJOR.MINOR.PATCH[letter]`, e.g. `v1.2.10d`). The `vc` verb uses a point system so small changes do not skip `Z`:

- **Points per section item** (short 1-3 words = minimum, 4-7 words = midpoint, 8+ words = maximum): `whats new` 4.0-8.0; `perf` and `ui` 1.0-3.0; `refactor` 1.0-2.0; `bug fixes` and `deps` 0.5-1.0; `test` 0.25-0.5; `breaking`, `why`, `known issues`, `next` are metadata (breaking triggers major).
- **MAJOR (X):** breaking changes, major rewrites (more than 50 features + bug fixes), or >50 features + bug fixes. Resets Y, Z and the letter.
- **MINOR (Y):** only when accumulated points since the last minor/major reach 100.0. Resets Z to 0, drops the letter, carries the remainder modulo 100.
- **PATCH (Z):** any normal release worth 1.0 or more points below 100.0 increments Z sequentially (never skip tens: 9 -> 10 -> 11). A whole-point release drops the letter; a fractional release keeps the numeric bump and adds the fraction's letter.
- **PATCH LETTER (`a`-`g`):** the fractional part of the release points selects the letter: `a` 0.01-0.14, `b` 0.15-0.28, `c` 0.29-0.42, `d` 0.43-0.56, `e` 0.57-0.70, `f` 0.71-0.85, `g` 0.86-0.99. A fractional release under 1.0 point keeps the current patch and takes its band letter (for example 0.50 -> `d`, 0.63 -> `e`). If that letter is not newer than the current one, advance to the next letter; after `g` (or a legacy higher letter) roll to the next patch. Explicit `hotfix:`/`micro fix:` always uses a letter.
- **Examples:** 0.50 points -> `v1.2.3d`; 0.63 points -> `v1.2.3e`; 6.38 points -> `v1.2.4c`; 2.00 points -> `v1.2.4`.

Accumulated points are derived from the `CHANGELOG.md` entries themselves (section items scored with the same rules); no separate state file is created. Any legacy `.gh-tool-version.json` file is ignored and removed by the next `vc`. Accumulation resets when a `breaking` entry appears or when the latest version moves outside `vc` in a way the changelog sequence cannot explain.

The `vc` verb is the mandatory commit workflow: `c`, `cm`, and `sh` all route through it, and any other commit body must match its template. It detects the latest version from `CHANGELOG.md` or commit history, adds the release points, bumps according to the rules above, and writes a concise title from the subject while putting the detailed items in the body under only the populated sections (`breaking`, `whats new`, `bug fixes`, `refactor`, `perf`, `ui`, `deps`, `why`, `test`, `known issues`, `next`). Keep the subject short, plain, and straight to the point; put details in the section arguments, never the title. The generated body is strictly lowercase with `vX.Y.Z[letter]`. It prepends the same version and populated sections to `CHANGELOG.md` before committing all of it in that one `vc` commit; the changelog itself does not add points. A release worth under 1.0 point bumps the patch letter automatically; trigger one explicitly with `hotfix: ...`, `micro fix: ...`, or a `hotfix:` section label.

Default `CHANGELOG.md` template (follow the user's own changelog template instead when they provide one):

```markdown
# **≡ CHANGELOG**

---

## [ vX.Y.Z[letter] ]

**⬩ section**

- item

---
```

No commit hash is embedded because the changelog entry lives in the same commit. Keep the header, `---` separators, bracketed version heading, `**⬩ section**` labels, and lowercase section items consistent for every new entry.

Examples: `1.0.0`, `1.1.0`, `1.1.1`, `1.2.10d`, `1.2.10g`, `2.0.0`.

For development builds, use a consistent development versioning convention when appropriate. Do not increment application versions arbitrarily for every commit. Follow the existing release strategy. `rel <tag>` publishes a release.

#### Scoring the staged diff (agents: MUST follow before writing a commit message)

Before scoring changes or writing a commit message, inspect all three:

```powershell
git status --short
git diff --cached --stat
git diff --cached
```

Rules:

1. **Score only the staged diff.** Do not estimate from memory, and do not score unstaged, untracked, or already-committed work. If nothing is staged, stage the intended files first (or ask the user which changes to stage). Never invent files or changes.
2. **Use only the script's own numbers.** Take categories, point ranges, bump thresholds, and the word-count rule (short 1-3 words = minimum, 4-7 = midpoint, 8+ = maximum) from `gh-tool.ps1`. Never invent point values, ranges, or version thresholds.
3. **Group, don't count lines.** Split the staged diff into logical changes (features, fixes, docs, tests), assign each to its matching section, and let the grouping decide the item count.
4. **Show the breakdown first.** In plain text, list each logical change, its assigned section, and the points it earns from the script's ranges, then the total against the existing accumulated points derived from `CHANGELOG.md` entries.
5. **Never force Major.** Do not bump X just because many features or high points were added. Only a real break or migration in an existing API, command, config, or workflow justifies `breaking` / Major.
6. **Let the script roll the version.** Pass the section items to `vc` (or `c` / `cm` / `sh`) and let `gh-tool.ps1` compute the final `vX.Y.Z[a-g]` bump and write `CHANGELOG.md` (points are derived from the changelog entries).
7. **Lowercase conditional sections only.** The final message includes only the relevant populated sections from `whats new`, `bug fixes`, `why`, `test` (plus `breaking` only when rule 5 truly applies), in the canonical order.
8. **Ask when something conflicts.** If the existing accumulated points, a previously assigned value, or a pre-existing category/state makes the score questionable or contradictory, stop and ask the user before committing.

### 3.5 Git safety

Before committing:

1. Inspect Git status (`st`).
2. Review the diff (`df`).
3. Identify changes belonging to the task.
4. Exclude unrelated user modifications.
5. Check for secrets (`sc`; the script also scans automatically).
6. Stage only intended files.
7. Create a descriptive commit.
8. Verify success (`lo 1`, `st`).

Never:

- Use `git reset --hard` without explicit approval.
- Use `git clean` destructively without explicit approval.
- Force-push without explicit approval.
- Rewrite shared history without explicit approval.
- Commit unrelated user changes.
- Amend an existing commit without authorization when it could affect user work.
- Claim a commit exists without verifying success.

### 3.6 GitHub and remote operations

A local commit and a remote push are different operations (`cm` is local, `c` pushes).

- Create local commits for completed changes.
- Push when authorized or covered by an explicit standing instruction. Such an instruction exists: the user always works through gh-tool.ps1 (Part 1), and its commit step also pushes the branch. Treat a non-force commit and push through that tool as authorized. Everything in Part 3.5 that needs approval still needs it.
- Do not expose private repository information.
- Do not change repository visibility without permission.
- Do not overwrite remote work.
- Verify successful pushes before reporting completion.

If the project is not a Git repository, do not initialize Git automatically unless requested or established as a project requirement (`in` creates the repo and the GitHub remote, so it is covered by this rule). Explain that Git is not configured when relevant.