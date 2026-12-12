---
name: setup-git-workflow
description: Install the issue, branch, worktree and pull request workflow in a GitHub repo, or update a repo that already has it.
disable-model-invocation: true
---

# Set up the Git workflow

Install an adapted copy of the workflow in the current repo. The repo owns its copy: Claude loads it in every session there, and changes to it are reviewed there like any other change.

The templates are in [templates/](templates/) next to this file. [templates/git-workflow.md](templates/git-workflow.md) is the workflow itself. Read it first.

## 1. Inspect

Find out as much as possible before asking anything:

- **GitHub:** `gh auth status`, then `gh repo view --json nameWithOwner,visibility,defaultBranchRef,hasIssuesEnabled`, the merge settings (`gh api repos/<repo>`), labels, open issues and whether Actions is enabled. Stop if there is no GitHub remote or `gh` isn't logged in, and say what is missing.
- **Base branch:** the branch that work is merged into. Usually the default branch, but check what `CLAUDE.md` and the recent history say.
- **Branch protection:** `gh api repos/<repo>/rules/branches/<base>` and `gh api repos/<repo>/branches/<base>/protection`. A 403 that mentions upgrading means the plan has none.
- **Local state:** uncommitted files and commits that aren't on GitHub yet. Branches start from the GitHub state, so unpushed commits on the base branch have to be pushed first. Ask before pushing them.
- **Existing rules:** `CLAUDE.md`, `AGENTS.md`, `.claude/rules/`, `CONTRIBUTING.md`, git hooks (`git config core.hooksPath`, `.githooks/`, `.husky/`), commit style, templates and workflows in `.github/`.
- **Versions:** existing `v*` tags, what creates them, which manifests hold a version, and what reads it.
- **Build and test:** the commands, how heavy they are, and which files a fresh worktree lacks because they aren't in git.
- **Backlog:** where planned work lives now.

If `.claude/rules/git-workflow.md` already exists, continue with "Updating" below.

## 2. Ask

Report where the repo's current rules contradict this workflow. Then ask about those conflicts and about anything the repo didn't answer, with a recommendation for each question:

- **Optional parts:** worktree per agent, version tags on merge, gh guide. Recommend the first two, and the guide only if several people or machines work on the repo.
- **What counts as breaking,** if version tags are wanted. Propose a definition that fits: the public API for a library, saved data for an app or game, the interface and config for a command-line tool or service.

## 3. Show the plan and wait

List the files to add or change, the rules that will be replaced, the labels and the GitHub settings. Change nothing until the user approves.

## 4. Set up GitHub

- Labels `chore` ("Tooling, settings, dependencies"), and `breaking` with version tags. Create `enhancement`, `bug` and `documentation` if they are missing.
- Merge settings:

  ```sh
  gh api -X PATCH repos/<repo> -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
    -F delete_branch_on_merge=true -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY
  ```

- An issue, "Set up the Git workflow", labelled `chore`.

## 5. Install

Work on `chore/<issue>-git-workflow`, in a worktree if that part was chosen.

| Template | Goes to | When |
|---|---|---|
| `git-workflow.md` | `.claude/rules/git-workflow.md` | always |
| `bug.md`, `feature.md` | `.github/ISSUE_TEMPLATE/` | always |
| `pull_request_template.md` | `.github/` | always |
| `setup-gh.md` | `docs/` | gh guide |
| `versioning.md` | `docs/` | version tags |
| `tag-on-merge.yml` | `.github/workflows/` | version tags |
| `next-version.sh` | `.github/scripts/` | version tags |
| `stamp-version-cargo.sh` | `.github/scripts/stamp-version.sh` | version in `Cargo.toml` |

- **Placeholders** look like `{{base}}`. Replace every one. `${{ … }}` in the workflow is GitHub's own syntax and stays.
- **Optional blocks** run from `IF <name>` to `END <name>`. Keep the content of those that apply and delete the others. Always delete the marker lines.
- **Plain wording:** the filled-in text must read as if it was written for this repo. Rewrap or reword around a placeholder where needed. Use realistic examples from the project.
- **The repo's own rules come first** for everything this workflow doesn't cover. If the repo forbids comments in code, for example, strip them from the scripts and the YAML.
- **Existing files:** never overwrite one without showing the difference first. Merge instead.
- **`CLAUDE.md`:** add a short section that points to `.claude/rules/git-workflow.md`, and replace the old rules the user agreed to drop. Two rules that contradict each other are worse than none. Create the file if it doesn't exist.

### Placeholders

| Placeholder | Meaning |
|---|---|
| `base`, `repo`, `repo-dir` | base branch, `owner/name`, folder name of the main checkout |
| `feature-title`, `feature-branch`, `fix-branch`, `fix-dir` | invented but realistic examples, such as `Export reports as CSV`, `feature/12-csv-export`, `fix/13-empty-report`, `13-empty-report` |
| `commit-example` | an example commit message from this project with two bullets |
| `test-evidence` | what proves a change here: test command, build, manual checks |
| `environment` | what a bug report should name, such as version and operating system |
| `extra-labels`, `glossary` | project labels with their meaning, path of the glossary |
| `worktree-setup` | what to copy, generate or install in a fresh worktree |
| `heavy-builds` | why builds must not run at the same time |
| `product`, `audience` | what is versioned and who notices a change, such as "the game", "players" |
| `breaking-definition`, `feature-definition` | one sentence and a list of concrete cases each |
| `manifests`, `version-location` | files that get the version, and where a user can read it |

### Optional blocks

| Block | Keep when |
|---|---|
| `gh-guide`, `worktrees`, `versions` | the part was chosen |
| `unprotected` | the base branch has no protection on GitHub |
| `extra-labels`, `glossary` | the project has them |
| `worktree-setup` | a fresh worktree needs more than a checkout |
| `heavy-builds` | parallel builds would overload the machine |
| `versions-tag-only` | nothing in the repo holds the version, or it is read from git |
| `versions-stamped` | a manifest must hold the version |
| `pre-1.0` | the latest version is 0.x or there is none |

### Versions

- The workflow counts up from the highest `vX.Y.Z` tag on GitHub, and from `v0.0.0` if there is none. Push existing tags first.
- Remove whatever creates versions now, such as a commit hook. Two systems would fight over the tags.
- For a manifest other than `Cargo.toml`, write a small `stamp-version.sh` that takes `vX.Y.Z` and updates the manifest and its lockfile.
- With `versions-stamped`, the workflow pushes to the base branch. If that branch is protected, the push fails unless GitHub Actions may bypass the rule. Prefer `versions-tag-only` there.

## 6. Check, then open the pull request

- No placeholder or marker is left. This must print nothing:

  ```sh
  grep -rnP '(?<!\$)\{\{|(<!--|#) (IF|END) ' .claude/rules/git-workflow.md .github docs/versioning.md docs/setup-gh.md
  ```

- `bash .github/scripts/next-version.sh <latest tag> chore/1-x not-breaking` prints the expected version.
- `stamp-version.sh` changes only version lines. Run it, check the diff and whether the package manager accepts the lockfile (`cargo metadata --locked`), then revert it.
- Read the finished rules once from top to bottom: no contradictions, nothing that isn't true for this repo.

Commit, push and open the PR with the new template. Merging is the user's step. Tell them what is left to do afterwards, such as turning off a replaced hook in their clone.

## Updating

The repo already has the workflow. Compare its files with the current templates. Differences are either adaptations to the project, which stay, or improvements in the template, which you propose one by one with the reason. Install the approved ones through an issue and a PR, as the repo's rules say.
