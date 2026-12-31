---
name: setup
description: Install the dev workflow (issues, branches, worktrees, pull requests, optional version tags, code rules) in a GitHub repo, or update a repo that already has it. Use only when the user asks for this setup or accepts the offer to set it up.
---

# Set up the dev workflow

Install an adapted copy of the workflow in the current repo. Claude loads it in every session there and follows it without being asked.

The user decides whether the copy is **shared** or **ignored**. Shared means that it is committed: the repo owns it, and changes to it are reviewed like any other change. Ignored means that it exists only on the user's computer, and the only thing other people see is an entry in `.gitignore`. This file describes the shared setup, and [ignored.md](ignored.md) says what is different when it is ignored.

The templates are in [templates/](templates/) next to this file. The workflow itself is in three of them. Read them first:

- [templates/git-workflow.md](templates/git-workflow.md) is the core. It loads in every session and every agent, so it holds only what always applies, and says when to read the other two.
- [templates/starting-work.md](templates/starting-work.md) and [templates/finishing-work.md](templates/finishing-work.md) hold the details. They go in a folder that nothing loads from by itself, and are read at the step that needs them.

This setup follows one of their rules from its first commit on: nothing it writes in git or on GitHub names an assistant as an author, so no `Co-Authored-By` line for one and no "Generated with" line. That holds for its issue and its pull request too.

## How to ask

Ask every question and get every approval with the interactive question tool, from the very first one on: `AskUserQuestion` in Claude Code, `ask_user` in Copilot CLI. This covers all steps and the files linked from here. Use plain chat text only if there is no such tool.

- Put the recommended answer first and say that it is recommended.
- `AskUserQuestion` takes up to four questions at once, with two to four options each. Ask several prompts in a row if that isn't enough. A question that depends on another answer comes in a later prompt.
- The user can always type an answer of their own instead of choosing one. Where the answer is free text, such as a name, say so in the question.
- Each question must make sense by itself, because the prompt can hide the text above it. Long material, such as the plan, goes in chat first, and the prompt then names what is being approved.
- If the user has to do something themselves, such as logging in, tell them what, then ask in a prompt whether it is done or they need help.

## 1. Get the project on GitHub

This comes before everything else, also before any other question. The rest of the setup works with the repo on GitHub.

1. **`gh` is installed and logged in.** Check with `gh auth status`. If it isn't, help the user fix it, then carry on here:
   - **Missing:** [templates/setup-gh.md](templates/setup-gh.md) has the install command for each system. Offer to run it. The new `gh` may only be found after a restart of the terminal and of this session.
   - **Not logged in:** ask the user to run `gh auth login` in their own terminal, because it needs their browser. Never ask for a token in chat.
2. **The repo is on GitHub.** Check with `git status` and `git remote -v`:
   - **No git repo or no remote:** offer to create the repo, and follow [new-repo.md](new-repo.md). It has its own confirmation and doesn't wait for the plan in step 4.
   - **A GitHub remote, but nothing pushed yet:** check what would be uploaded, as [new-repo.md](new-repo.md) describes, and ask before you push the base branch.
   - **A GitHub remote with another name than `origin`:** use that one and don't create another. Write its name instead of `origin` in the commands of the installed workflow. If there are several, ask which one.

**This step is only the start of the setup.** As soon as the repo is on GitHub, go on with step 2 right away, in the same turn and without asking whether to continue. That holds whichever way it got there: it was there already, you just created it, or you just pushed to it for the first time. After a login or an install, check again and go on with the next point in the same way.

Stop only if the user doesn't want to log in or doesn't want a repo on GitHub, or if the only remotes are on another host. Say why the setup can't go on.

## 2. Inspect

Find out as much as possible before asking anything else:

- **GitHub:** `gh repo view --json nameWithOwner,visibility,defaultBranchRef,hasIssuesEnabled`, the merge settings (`gh api repos/<repo>`), labels, open issues and pull requests, the user's permission (`gh repo view --json viewerPermission`) and whether Actions is enabled (`gh api repos/<repo>/actions/permissions`).
- **Stop and say what is missing** if the user can't push to the repo, or a pull request with this setup is already open.
- **What sharing needs:** the user must be an admin of the repo, because of the merge settings. If they aren't, the workflow can only be ignored. Version tags also need Actions. If it is disabled, ask them to enable it once they choose version tags.
- **Base branch:** the branch that work is merged into. Usually the default branch, but check what `CLAUDE.md` and the recent history say.
- **Branch protection:** `gh api repos/<repo>/rules/branches/<base>` and `gh api repos/<repo>/branches/<base>/protection`. A 403 that mentions upgrading means the plan has none.
- **Local state:** uncommitted files and commits that aren't on GitHub yet. Branches start from the GitHub state, so unpushed commits on the base branch have to be pushed first. Ask before pushing them.
- **Existing rules:** `CLAUDE.md`, `AGENTS.md`, `.claude/rules/`, `CONTRIBUTING.md`, git hooks (`git config core.hooksPath`, `.githooks/`, `.husky/`), commit style, templates and workflows in `.github/`.
- **Branch names:** the names of the remote branches and of the last merged pull requests (`gh pr list --state merged --limit 50 --json headRefName`), and what `CONTRIBUTING.md`, a hook or a rule on GitHub demands. Ignore branches that tools create, such as `dependabot/...` and `copilot/...`.
- **Versions:** existing tags, what creates them (a release tool such as semantic-release, a hook, a workflow, a person), which manifests hold a version, and what reads it. Also whether the repo is a monorepo whose packages are released separately.
- **Rust versions:** with version tags, the repo gets one version, equal to its tag. "Rust" below says what to look for.
- **Line endings:** the `eol` and `text` rules in `.gitattributes`, and the files that are stored with CRLF: `git ls-files --eol | grep -E '^i/(crlf|mixed)'`.
- **Languages:** which code rules fit. See "Code rules" below.
- **Build and test:** the commands, how heavy they are, and which files a fresh worktree lacks because they aren't in git.
- **Other people:** who else commits or opens pull requests, and whether the repo already has files for Claude in git.
- **Backlog:** where planned work lives now.
- **Interview skills:** whether the plugin `mattpocock-skills` is installed (`claude plugin list`).
- **Auto-update:** only in Claude Code, and only if `claude plugin list` shows `dev-workflow@woosar`. `autoUpdate` in the `woosar` entry under `extraKnownMarketplaces` in the user's `settings.json` decides. If it isn't there, the one in `plugins/known_marketplaces.json` does, and without either it is off. Both files are in `~/.claude/`, or in `$CLAUDE_CONFIG_DIR` if that is set.
- **Assistants:** whether the repo is used with GitHub Copilot: `.github/copilot-instructions.md`, `.github/instructions/`, `copilot/...` branches, or a setup that runs in Copilot right now.

If `.claude/rules/git-workflow.md` or `.github/instructions/git-workflow.instructions.md` already exists, continue with "Updating" below.

## 3. Ask

First ask whether to share or ignore the workflow, because the other questions depend on it:

- **Share or ignore.** Always ask, even if the answer looks obvious. Explain both: shared, everyone who works on the repo gets the files, the issue templates come with them, and version tags are possible. Ignored, nobody else is bothered with them, but there are no templates and no version tags. Recommend ignoring it if other people work on the repo and nothing shows that they use Claude or Copilot, and sharing it otherwise. If the user wants it ignored, read [ignored.md](ignored.md) before you go on.

Report where the repo's current rules contradict this workflow. Then ask about those conflicts and about anything the repo didn't answer, with a recommendation for each question. Whatever the answers are, issues first, the interview, the plan review, filing findings and pull requests are always part of the workflow:

- **Assistants:** Claude, GitHub Copilot or both. Recommend Claude only, unless you found signs of Copilot. This file describes the setup for Claude. With Copilot, read [copilot.md](copilot.md) too before you go on.
- **Optional parts:** worktree per agent, the code rules that fit the repo, gh guide. Recommend the first two, and the guide only if several people or machines work on the repo.
- **Branch names.** Always ask, and recommend what the repo already does. If it has no clear scheme, recommend the first choice:
  - **`<type>/<issue>-<summary>`,** with the types `feature`, `fix`, `chore` and `docs`. The type also decides the version, if there are version tags.
  - **The team's own scheme,** taken as it is, with an issue number only if the scheme has one. Say what you found, with two or three real names. The version then comes from the type label of the issue that a pull request closes, and never from the branch name.
- **Version tags.** Always ask if the workflow is shared. With them, every merged pull request gets the next version, at least a PATCH, and a GitHub Release, from GitHub Actions and never from Claude. There is one version for the whole repo and never one per package. Without them, nothing about versions is installed.
  - **Recommend none** if the repo has its own release system, or is a monorepo whose packages are released separately. The release system then stays as it is.
  - **Recommend them** otherwise.
  - **The user wants them in place of an existing release system:** two systems would fight over the tags, so show what would be removed and ask.
- **Rust versions.** Only with version tags. Ask about crates with another version and about the version of a Tauri app, as "Rust" below says.
- **Line endings.** Only with version tags, because of the scripts that come with them. They run on Linux and fail there with CRLF, which Git for Windows writes by default. If `.gitattributes` has no such rule yet, propose `* text=auto eol=lf`. If files are stored with CRLF, also ask whether to convert them to LF. Name them, or say how many there are, and say that open branches that touch them can get conflicts. They work as before if the user leaves them.
- **Interview skills.** Before Claude works on an existing issue, it goes into plan mode and interviews the user, with two skills from the plugin `mattpocock-skills`. If it is missing, recommend it, and install it only if the user agrees: `claude plugin install mattpocock-skills@claude-plugins-official`. The workflow also works without it.
- **Auto-update.** If it is off, ask whether to turn it on, and recommend it. Explain that Claude Code then downloads and runs new versions of this plugin without asking each time, and that this affects only the user's own computer. Ask once per run.
- **What counts as breaking.** Only with version tags. Propose a definition that fits: the public API for a library, saved data for an app or game, the interface and config for a command-line tool or service.

## 4. Show the plan and wait

List the files to add or change, the rules that will be replaced, the labels and the GitHub settings, and auto-update if the user wants it. Say that commits and pull requests will no longer name the assistant as an author, and that in a shared setup this applies to everyone who works on the repo. Then ask for approval in a prompt, with the options to go ahead or to change something. Change nothing until the user approves. Only the GitHub repo from step 1 may exist by then, because the user has confirmed that separately.

## 5. Set up labels and merge settings

- Label `chore` ("Tooling, settings, dependencies"), and with version tags also `breaking` ("Breaks something users rely on"). Create `enhancement`, `bug` and `documentation` if they are missing.
- Merge settings:

  ```sh
  gh api -X PATCH repos/<repo> -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
    -F delete_branch_on_merge=true -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY
  ```

- An issue, "Set up the dev workflow", labelled `chore`.

## 6. Install

Work on `chore/<issue>-dev-workflow`, or a name that fits the team's own scheme, in a worktree if that part was chosen. If you can't write in the worktree folder, ask the user to run `/add-dir` with its full path.

| Template | Goes to | When |
|---|---|---|
| `git-workflow.md` | `.claude/rules/git-workflow.md` | always |
| `starting-work.md`, `finishing-work.md` | `.claude/workflow/`, never `.claude/rules/`, where they would load in every session | always |
| `bug.md`, `feature.md` | `.github/ISSUE_TEMPLATE/` | always |
| `pull_request_template.md` | `.github/` | always |
| `setup-gh.md` | `docs/` | gh guide |
| `versioning.md` | `docs/` | version tags |
| `tag-on-merge.yml` | `.github/workflows/` | version tags |
| `next-version.sh` | `.github/scripts/` | version tags |
| `stamp-version-cargo.sh` | `.github/scripts/stamp-version.sh` | version tags, and the version is in `Cargo.toml` |
| `rust.md`, `python.md`, `csharp-unity.md`, `tauri.md` | `.claude/rules/` | code rules, see below |

`.claude/settings.json` changes too, and with version tags the root `.gitattributes`; see "Attribution", "Access to the worktrees" and "Line endings" below.

- **Placeholders** look like `{{base}}`. Replace every one. `${{ … }}` in the workflow is GitHub's own syntax and stays.
- **Optional blocks** run from `IF <name>` to `END <name>`. Keep the content of those that apply and delete the others. Always delete the marker lines. A block can be inside another one: deleting the outer one deletes both.
- **Plain wording:** the filled-in text must read as if it was written for this repo. Rewrap or reword around a placeholder where needed. Use realistic examples from the project.
- **The repo's own rules come first** for everything this workflow doesn't cover. If the repo forbids comments in code, for example, strip them from the scripts and the YAML.
- **Existing files:** never overwrite one without showing the difference first. Merge instead.
- **`CLAUDE.md`:** add a short section that points to `.claude/rules/git-workflow.md`, and replace the old rules the user agreed to drop. Two rules that contradict each other are worse than none. Create the file if it doesn't exist.

### Attribution

By default, Claude Code adds a `Co-Authored-By` line to commits, a "Generated with" line to pull requests and, in some sessions, a link to the session. The workflow forbids all three. Turn them off in `.claude/settings.json` too, so it doesn't depend on the rule alone. Always do this, with or without worktrees:

```json
{
  "attribution": {
    "commit": "",
    "pr": "",
    "sessionUrl": false
  }
}
```

- Create the file if it doesn't exist. Otherwise add the entry and keep everything else. If the repo already sets a text of its own there, show it and ask which one stays.
- Don't shorten it to `"attribution": false`. Claude Code before v2.1.281 rejects that and then skips the whole file.
- Copilot has a setting of its own; see [copilot.md](copilot.md).

### Access to the worktrees

With the `worktrees` part, add the worktree folder to `.claude/settings.json`, and keep whatever else is in there:

```json
{
  "permissions": {
    "additionalDirectories": ["../<repo-dir>.wt"]
  }
}
```

Worktrees are outside the folder that a session starts in. Without this entry, Claude asks for permission at every step there. It takes effect once the user has merged it and accepted it in the trust dialog, so mention it in the plan and in the PR.

### Line endings

Only with version tags.

- Add `* text=auto eol=lf` to the root `.gitattributes`, or create the file. Put the line first: later lines win, so exceptions such as `*.png -text` or `*.bat text eol=crlf` stay in force. Replace an older `* text=auto`, and keep everything else.
- If the user agreed to convert files, run `git add --renormalize .` and commit the result by itself. Before that, `git diff --cached --ignore-space-at-eol --stat` must print nothing, or more than line endings changed. Files that need CRLF, such as `*.bat` and `*.cmd`, get an exception first.
- If the user declined the rule, add only `/.github/scripts/*.sh text eol=lf`.

### Auto-update

If the user wants it, set `"autoUpdate": true` next to `source` in the existing `woosar` entry in their own `settings.json`, the file from step 2. Keep everything else, and check that the file is still valid JSON. If the entry isn't there, don't add one: ask the user to turn auto-update on in `/plugin` > Marketplaces > woosar.

It is the user's own choice, so it never goes into the repo's `.claude/settings.json` or into the PR.

### Code rules

| Template | Fits |
|---|---|
| `rust.md` | a repo with a `Cargo.toml` |
| `python.md` | a repo with maintained Python code (`pyproject.toml`, `setup.py`, `requirements*.txt` or several modules), not one with only a stray script |
| `csharp-unity.md` | a Unity project (`ProjectSettings/ProjectVersion.txt`), not other C# |
| `tauri.md` | a Tauri app (`tauri.conf.json`) with a TypeScript frontend |

- They are the plugin author's opinions, not part of the workflow. Say so, name the rules the existing code breaks most, and let the user drop any of them.
- If the repo's own rules contradict one, show both and ask which one stays. Change the installed copy accordingly.
- Installing them changes no code. Never start refactoring existing code to match them unless the user asks.
- Their `paths` frontmatter makes them load only for matching files. Adjust the paths if the code lives in an unusual place, and keep the frontmatter.

### Placeholders

| Placeholder | Meaning |
|---|---|
| `plugin-version` | `version` in `../../.claude-plugin/plugin.json`, seen from this file. It tells the plugin later whether the copy is outdated. If that file doesn't exist, delete the whole line |
| `base`, `repo`, `repo-dir` | base branch, `owner/name`, folder name of the main checkout |
| `feature-title`, `feature-branch`, `fix-branch`, `fix-dir` | invented but realistic examples, such as `Export reports as CSV`, `feature/12-csv-export`, `fix/13-empty-report`, `13-empty-report`. With the team's own scheme, the branches follow it, and the folder is the branch name with `-` instead of `/` |
| `branch-scheme` | the team's own scheme for branch names, as a pattern with a short explanation, such as "`<initials>/<summary>`, with the initials of whoever does the work" |
| `commit-example` | an example commit message from this project with two bullets |
| `test-evidence` | what proves a change here: test command, build, manual checks |
| `environment` | what a bug report should name, such as version and operating system |
| `extra-labels`, `glossary` | project labels with their meaning, path of the glossary |
| `worktree-setup` | what to copy, generate or install in a fresh worktree |
| `heavy-builds` | why builds must not run at the same time |
| `code-rules` | the installed code rule files, such as `.claude/rules/rust.md` |
| `product`, `audience` | what is versioned and who notices a change, such as "the game", "players" |
| `breaking-definition`, `feature-definition` | one sentence and a list of concrete cases each |
| `manifests`, `version-location` | files that get the version, such as "every `Cargo.toml` and `Cargo.lock`", and where a user can read it |

### Optional blocks

| Block | Keep when |
|---|---|
| `shared` | the workflow is committed |
| `ignored` | the workflow is ignored; see [ignored.md](ignored.md) |
| `tags` | version tags were chosen |
| `no-tags` | they weren't, or the workflow is ignored |
| `branch-types` | branches are named `<type>/<issue>-<summary>` |
| `own-branch-names` | the team's own scheme was chosen |
| `issue-type` | the version can come from the label of an issue: with `copilot`, `own-branch-names` or both |
| `gh-guide`, `worktrees`, `code-rules` | the part was chosen |
| `claude-only` | the repo is for Claude and not for Copilot |
| `copilot` | the repo is for Copilot, alone or together with Claude; see [copilot.md](copilot.md) |
| `unprotected` | the base branch has no protection on GitHub |
| `extra-labels`, `glossary` | the project has them |
| `worktree-setup` | a fresh worktree needs more than a checkout |
| `heavy-builds` | parallel builds would overload the machine |
| `versions-tag-only` | version tags were chosen, and nothing in the repo holds the version, or it is read from git |
| `versions-stamped` | version tags were chosen, and a manifest must hold the version |
| `pre-1.0` | the latest version is 0.x or there is none |

### Versions

Only with version tags. Without them, skip "Rust" below too, and leave whatever creates versions now as it is.

- The workflow counts up from the highest `vX.Y.Z` tag on GitHub, and from `v0.0.0` if there is none. Existing local tags have to be on GitHub first.
- If a manifest or a published release has a higher version than the highest tag, the first merge would go back to a lower one. Ask the user to push a starting tag with the current version before they merge, and give them the commands. Don't push it yourself.
- Remove whatever creates versions now, as agreed in step 3.
- `tag-on-merge.yml` runs on the push that a merge makes. A push without a pull request gets no version, and a stack that is merged at once gets one for each of its pull requests.
- For a manifest other than `Cargo.toml`, write a small `stamp-version.sh` that takes `vX.Y.Z` and updates the manifest and its lockfile.
- With `versions-stamped`, the workflow pushes to the base branch. If that branch is protected, the push fails unless GitHub Actions may bypass the rule. Prefer `versions-tag-only` there.

### Rust

`stamp-version-cargo.sh` keeps one version for the whole repo. After each merge, it writes the new one into every crate that has the current version, into the path dependencies on those crates and into the lockfiles. It doesn't publish to crates.io, and it needs `cargo` on the runner, which `ubuntu-latest` has.

- **Workspaces:** find every `Cargo.toml` with `git ls-files`, and the workspace each one belongs to with `cargo metadata --no-deps`. A repo can have several, such as a separate `src-tauri`, and packages outside of any. Fill in the list `workspaces` at the top of the script with their folders, such as `workspaces=(. app/src-tauri)`. The first one says what the current version is: from `[workspace.package]`, else from its root `[package]`, else the version that most crates share. Leave out a workspace only if it has a version of its own and uses no crate of the others.
- **Crates with another version** stay as they are. List them and ask whether to set them to the repo's version once, so they move along from then on. If the user agrees, change the path dependencies on them and the lockfiles too. If two versions are equally common and nothing above decides, the user has to choose one, because the script fails otherwise.
- **Version ranges:** the script stops at a path dependency on one of these crates with a range such as `version = ">=0.3, <0.5"`. Propose a single version there.
- **Tauri:** a `version` in `tauri.conf.json`, `tauri.conf.json5` or `Tauri.toml` wins over the one in `Cargo.toml`, and the script doesn't change it, so the app would keep showing the old one. Also check the files for single platforms, such as `tauri.windows.conf.json`. Propose to remove the entry: Tauri then uses the version in `Cargo.toml`. Ask what to do instead of proposing that in two cases:
  - **It is a path to a `package.json`.** That file holds the version then, and something else may rely on it.
  - **The app is built for Android or iOS** (`gen/android` or `gen/apple` next to the config). Those builds don't use the version in `Cargo.toml`. Without the entry, each of them gets version 1.0, and on Android also the version code 1, which a phone refuses as an update of a higher one. If the entry goes, the mobile build has to pass the version, as in `tauri android build --config '{"version":"1.4.2"}'`.

## 7. Check, then open the pull request

- No placeholder or marker is left. This must print nothing. Leave out the files that weren't installed:

  ```sh
  grep -rnP '(?<!\$)\{\{|(<!--|#) (IF|END) ' .claude/rules/git-workflow.md .claude/workflow .github docs/versioning.md docs/setup-gh.md
  ```

- With version tags, `bash .github/scripts/next-version.sh <latest tag> chore/1-x not-breaking` prints the next PATCH. With the team's own branch names, `bash .github/scripts/next-version.sh <latest tag> "" not-breaking feature` prints the next MINOR.
- Without version tags, the installed files don't mention them. This must print nothing. With Copilot, use the paths from [copilot.md](copilot.md):

  ```sh
  grep -rnE 'tag-on-merge|next-version|versioning\.md|`breaking`' .claude/rules/git-workflow.md .claude/workflow .github/ISSUE_TEMPLATE .github/pull_request_template.md
  ```

- `stamp-version.sh`, if it was installed, changes only version lines. Commit first, then run it with the next version and look at the diff. The package manager has to accept the lockfile: for Rust, run `cargo metadata --locked --format-version 1` in every listed workspace. Then revert only the files that the script changed.
- No installed file has CRLF. `git ls-files --eol <files>` shows `i/lf` for all of them, and `w/lf` too for the scripts.
- `.claude/settings.json` is valid JSON and has the `attribution` entry. With worktrees, it also names the right folder.
- `git log --format=%B origin/<base>..` names no assistant as an author, and neither does the text of the pull request.
- Every workflow file that `git-workflow.md` names exists at that path.
- Read the finished rules once from top to bottom: no contradictions, nothing that isn't true for this repo.

Commit, push and open the PR with the new template. Merging is the user's step. Mention that `/dev-workflow:issues` plans all open issues at once and builds them as stacked pull requests. With version tags, tell them that the merge should create the first one. Also tell them what is left to do afterwards, such as turning off a replaced hook in their clone. Never create a missing tag yourself: look at the workflow run instead.

## Updating

`/dev-workflow:update` is the short way: it updates the plugin too and asks for approval only once. Running this setup again keeps working.

The repo already has the workflow. `git ls-files` shows whether its files are shared, and `git check-ignore` whether they are ignored. Keep it that way, but mention that it can be switched. If the user wants that, follow "Switching" in [ignored.md](ignored.md).

**The earlier answers:** read them from the installed files, show them, and ask in one question whether to keep them (recommended) or to change any:

- **Branch names:** the section "Branches" of the workflow.
- **Version tags:** they are on if `.github/workflows/tag-on-merge.yml` came from this setup. An ignored workflow never has them.
- **Optional parts:** worktrees, gh guide, code rules.

Take only the template blocks that fit these answers. If the user wants to change one, ask its question from step 3 again, and apply the change through the same issue and pull request as the rest:

- **Other branch names:** change everything that the blocks `branch-types`, `own-branch-names` and `issue-type` cover, in the workflow, `tag-on-merge.yml` and `docs/versioning.md`. Install the current `next-version.sh`. Existing branches keep their names.
- **No version tags any more:** remove `tag-on-merge.yml`, `next-version.sh`, `stamp-version.sh`, `docs/versioning.md`, what only they need, such as a line for the scripts in `.gitattributes`, and every rule about versions. Existing tags, releases and labels stay, and so do the versions in the manifests.
- **Version tags from now on:** ask the questions that depend on them, and do the parts of steps 5 to 7 that say "with version tags".

**The whole workflow in one file:** copies from older versions have no `starting-work.md` and `finishing-work.md`, and everything is in `git-workflow.md`. Propose the split as one improvement: less text loads in every session. To apply it, move each section to the file that has it in the templates, with the project's own changes, and add "What to read when". Sections that only the project has stay in `git-workflow.md`, unless they clearly belong to one step. Change the paths in the pull request template and, with version tags, in `docs/versioning.md` too.

If the user declines the split, the single file goes on working. Then put improvements from all three templates into the matching sections of that file, and leave out "What to read when" and every mention of the other two files.

**Rust and line endings,** only with version tags: copies from older versions have a `stamp-version.sh` that handles only one shared version in the root `Cargo.toml`, and no rule for line endings. Look at the repo as step 2 and "Rust" say, and propose what applies, each as an improvement of its own:

- the new script, with its list of workspaces. A script that the project wrote itself stays, unless the user wants to replace it
- crates with another version, if there are any
- the version in the Tauri config
- the rule in `.gitattributes`, and converting files that are stored with CRLF

**Attribution:** copies from older versions don't say that an assistant is never named as an author, and the repo lacks the settings for it. Propose the rule and the settings from "Attribution" together, as one improvement, and say that it applies to everyone if the files are shared. For Copilot, [copilot.md](copilot.md) has the setting, and for ignored files, [ignored.md](ignored.md) says where the settings go. Commits that are already merged stay as they are.

Compare its files with the current templates. Differences are either adaptations to the project, which stay, or improvements in the template, which you propose with the reason, each as its own question. Install the approved ones through an issue and a PR, as the repo's rules say. If the files are ignored, change them directly instead.

The line `<!-- dev-workflow <version> -->` near the top of the installed workflow says which version of the plugin it was made from. If it is missing, the copy is older than that line. If the version is newer than this plugin, stop and ask the user to update the plugin first.

Every update sets that line to the current version, or adds it, even if the user declines improvements. It isn't a question of its own. The placeholder `plugin-version` above says where the version comes from.

If the repo is set up for only one assistant, also ask whether to add the other one. [copilot.md](copilot.md) says how.

If auto-update is off, ask about it here too, as in step 3. Turn it on as step 6 says, once the user agrees.
