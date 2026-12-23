# Setting up the workflow without sharing it

Read this only when the user wants the workflow ignored. The files then exist only in their checkout, and the only thing that gets committed is an entry in `.gitignore`. [SKILL.md](SKILL.md) still applies. This file says what is different.

## What is left out

- **Questions:** skip the gh guide, version tags, Rust versions, line endings and what counts as breaking. Whatever creates versions now stays as it is.
- **Labels and merge settings (step 5):** change no labels and no settings.
- **Files:** no issue or pull request templates, nothing in `.github/workflows/`, `.github/scripts/` or `docs/`, and no change to `CLAUDE.md`, `.gitattributes` or any other file that is in git.

## Install

| What | Goes to |
|---|---|
| `git-workflow.md` | `.claude/rules/git-workflow.md` |
| `starting-work.md`, `finishing-work.md` | `.claude/workflow/` |
| chosen code rules | `.claude/rules/` |
| the `attribution` entry, and access to the worktree folder with the `worktrees` part | `.claude/settings.local.json`, with the same content that `SKILL.md` shows for `.claude/settings.json` |

Write these files straight into the main checkout, not into a worktree, and keep what is already in `settings.local.json`. If git tracks a file with one of these names, stop and ask: it belongs to everyone.

- **Optional blocks:** keep `ignored` and `no-tags`. Delete `shared`, `tags`, `gh-guide`, `code-rules` and both `versions-` blocks. The `ignored` blocks already say where an agent in a worktree finds the code rules.
- **The repo's shared rules win.** Where `CLAUDE.md`, `CONTRIBUTING.md` or another file in git contradicts the workflow, change the installed copy and not that file. If the conflict is about a guardrail, ask.
- **Describe the repo as it is:**
  - Only labels that exist. Change the table with the type labels to match, and drop it if nothing fits.
  - The merge method the repo uses. Reword every sentence that mentions squash merges if it uses another one.
  - If the repo has its own issue or pull request templates, say that they are used, in place of the sections listed in the workflow.

## The entry in `.gitignore`

- If git tracks nothing in `.claude/`, one line is enough: `.claude/`. Otherwise list only the installed files, such as `/.claude/rules/git-workflow.md` and `/.claude/workflow/`, so the tracked ones and new shared ones are not affected.
- Skip this if `git check-ignore` already matches every installed file. There is nothing to commit then.
- The entry gets in through an issue and a pull request like any other change, on a branch from the base branch. Keep the wording neutral, such as "Ignore local Claude settings", and don't describe the workflow there: for everyone else it is one line in `.gitignore`.
- Until that is merged and pulled, `git status` shows the files in the main checkout as untracked. Tell the user not to commit them.

## With Copilot

[copilot.md](copilot.md) says where the files go. In addition:

- List each installed file in `.github/instructions/` and `.github/dev-workflow/` in `.gitignore`. Never ignore `.github/` or the whole folder.
- **Attribution:** put the setting in `.github/copilot/settings.local.json` instead of `.github/copilot/settings.json`, keep what is already in there, and list the file in `.gitignore`.
- `.github/copilot-instructions.md`: if it doesn't exist, create it and ignore it too. If it is in git, leave it alone, and tell the user to ask Copilot to read the workflow file when they start on an issue.
- In the installed workflow, change the paths in the worktree section to `.github/instructions/` and `.github/dev-workflow/`. Delete the section "Copilot cloud agent" and the point that refers to it: that agent only sees what is in git.
- Ask the user to check in a new Copilot session that it knows the rules, because they are in ignored files.

## Check

- No placeholder or marker is left, and nothing points to a file that isn't there. Both must print nothing. With Copilot, check the files in `.github/instructions/` and `.github/dev-workflow/` instead:

  ```sh
  grep -rnP '(?<!\$)\{\{|<!-- (IF|END) ' .claude/rules/git-workflow.md .claude/workflow
  grep -rnE 'tag-on-merge|versioning\.md|setup-gh' .claude/rules/git-workflow.md .claude/workflow
  ```

- `.claude/settings.local.json` is valid JSON and has the `attribution` entry, unless the repo is for Copilot only. With Copilot, `.github/copilot/settings.local.json` is valid JSON and has `"includeCoAuthoredBy": false`.
- `git check-ignore <file>` prints every installed file, with the new `.gitignore` in place. Check it in the branch's worktree or checkout: the files don't have to exist there.
- The pull request changes `.gitignore` and nothing else.

Then tell the user:

- The rules load in the next session, and the pull request doesn't have to be merged for that.
- Every new clone needs the setup again.
- `git clean` with `-x` or `-X` deletes ignored files.

## Switching

### From shared to ignored

1. Show what gets removed from the repo: every file that came from the setup, the section in `CLAUDE.md`, the `attribution` entry and the worktree folder in `.claude/settings.json`, and `includeCoAuthoredBy` in `.github/copilot/settings.json`. Say that everyone else loses the workflow too, and that merges no longer create version tags or releases if they do so now. If the user wants to keep some of it for the others, such as the issue templates, leave that in git and let the rules describe it. Labels and repo settings stay as they are.
2. Copy the rule files and the workflow folder to a folder outside the repo and adapt the copies there as described above, so the project's own changes stay. Don't touch the originals in the main checkout yet.
3. Remove the files and add the entry in `.gitignore` through one issue and one pull request, following the rules that still apply.
4. **The files disappear from the main checkout when the user pulls the merge,** because git deletes what it no longer tracks. Tell them where the copies are and to come back after the merge. Then pull, put the copies in place, add the local settings as "Install" and "With Copilot" say, and check everything.

Switching to an older branch that still has the files replaces the ignored ones, and switching back deletes them. Tell the user to keep the copies until those branches are gone.

### From ignored to shared

Do the setup in `SKILL.md` from step 1, including the questions that were skipped. Use the installed rule and workflow files as the starting point instead of the templates, so the project's own changes stay, and add the `shared` blocks in place of the `ignored` ones. If the user chooses version tags, the `tags` blocks also replace the `no-tags` ones. The pull request also removes the entry from `.gitignore`. Keep a copy of the local files until it is merged and pulled: the merged version replaces them. Afterwards, remove the `attribution` entry and the worktree folder from `.claude/settings.local.json`, because `.claude/settings.json` has them now, and `includeCoAuthoredBy` from `.github/copilot/settings.local.json` for the same reason.
