# Setting up a repo for GitHub Copilot

Read this only when the repo is for Copilot, alone or together with Claude. [SKILL.md](SKILL.md) still applies. This file says what is different. If the workflow is ignored instead of shared, [ignored.md](ignored.md) changes a few of these points.

## Where the rules go

Copilot reads `.github/instructions/*.instructions.md`, and not `.claude/rules/`. The rules exist only once, so nobody has to change them in two places:

| Template | Copilot only, or both |
|---|---|
| `git-workflow.md` | `.github/instructions/git-workflow.instructions.md` |
| `starting-work.md`, `finishing-work.md` | `.github/dev-workflow/`, with the same names |
| `rust.md`, `python.md`, `csharp-unity.md`, `tauri.md` | `.github/instructions/<name>.instructions.md` |

Everything else goes where `SKILL.md` says. Keep the blocks `copilot` and `issue-type`, and delete the blocks `claude-only`.

- **Frontmatter:** Copilot uses `applyTo`, one string with comma-separated globs, instead of `paths`. Write a pattern with braces as separate patterns. The workflow has no frontmatter in the template and gets `applyTo: "**"`. The frontmatter comes first in the file, above the title and the line with the plugin version.

  ```yaml
  ---
  applyTo: "**/*.rs,**/Cargo.toml"
  ---
  ```

- **`.github/copilot-instructions.md`:** add this section. Copilot always loads this file, but the one with the workflow only once it works with a file, which is too late for "address issue 12". Create the file if it doesn't exist, and replace old rules as agreed, as with `CLAUDE.md`.

  ```markdown
  ## Git and GitHub workflow

  Read `.github/instructions/git-workflow.instructions.md` and follow it before you work on an issue, change anything, or run `git` or `gh`.
  ```

- **`.github/dev-workflow/`** holds plain files without frontmatter, which Copilot reads only when the workflow says so. Don't confuse it with `.github/workflows/`, which belongs to GitHub Actions.
- **Attribution:** Copilot CLI adds a `Co-authored-by` line for itself to commits. Turn it off in `.github/copilot/settings.json`. Create the file if it doesn't exist, and otherwise keep everything else in it:

  ```json
  {
    "includeCoAuthoredBy": false
  }
  ```

- **Paths in the other files:** the workflow files, `docs/versioning.md` and `.github/pull_request_template.md` mention `.claude/workflow/`, the workflow files also call the first one `git-workflow.md`, and the placeholder `code-rules` lists rule files. Use the paths from the table there.

## Copilot only

- Install nothing in `.claude/`, and don't create or change `CLAUDE.md`. That leaves out `.claude/settings.json` too, with everything that `SKILL.md` puts in it.
- The workflow names Claude's tools and commands, and the section "In GitHub Copilot" in it says what to use instead. Merge the two: write the Copilot version into the steps, then drop that section and everything that only fits Claude. Write "Copilot" where the text says "Claude". This must print nothing afterwards:

  ```sh
  grep -rniE 'claude|PlanMode|AskUserQuestion|reload-plugins' .github docs/versioning.md
  ```

  Mentions of Claude that the repo already had for its own reasons may stay.

## Claude and Copilot

- Keep Claude's steps in the workflow as they are, together with the section "In GitHub Copilot". Where `docs/versioning.md` says that Claude never tags, name both.
- Claude gets a pointer in `.claude/rules/` for each rule file, with the same name as in a Claude-only repo.
  - **Workflow:** no frontmatter, and an import as the only line, so it loads in every session:

    ```markdown
    @../../.github/instructions/git-workflow.instructions.md
    ```

  - **`starting-work.md` and `finishing-work.md`:** no pointer. The workflow names their path in `.github/dev-workflow/`.
  - **Code rules:** the `paths` from the template and one sentence. Don't use an import here: Claude loads imported files right away and ignores `paths`, so every code rule would be in every session.

    ```markdown
    ---
    paths:
      - "**/*.rs"
      - "**/Cargo.toml"
    ---

    Read `.github/instructions/rust.instructions.md` before you write or review code in these files, and follow it.
    ```

- `CLAUDE.md` and `.claude/settings.json` are set up as in a Claude-only repo.

## Tell the user

- **Attribution:** the setting in `.github/copilot/settings.json` is for Copilot CLI. Everywhere else in Copilot, only the rule in the workflow applies.
- **Worktrees** are outside the folder that a session starts in. In Copilot CLI, `/add-dir` with the full path of the worktree folder allows access to it. `.claude/settings.json` is only for Claude.
- **Interview skills:** in Copilot, Matt Pocock's skills come from his own marketplace. Recommend them, and install them only if the user agrees:

  ```sh
  copilot plugin marketplace add mattpocock/skills
  copilot plugin install mattpocock-skills@mattpocock
  ```

- **JetBrains IDEs and the cloud agent** on GitHub follow the installed files too, once they are merged.
- **The cloud agent** works on `copilot/...` branches, which say nothing about the kind of change. With version tags, the version then comes from the label of the issue that the pull request closes.

## Adding Copilot to a repo that has the workflow for Claude

Move each file from `.claude/rules/` that came from this setup to its place in `.github/instructions/`, and the files from `.claude/workflow/` to `.github/dev-workflow/`, with `git mv`, so the project's own adaptations stay. Change the frontmatter, add the `copilot` blocks from the templates, change the paths that they mention, and leave a pointer behind in `.claude/rules/`. Add `.github/copilot/settings.json`. With version tags, add the `copilot` and `issue-type` blocks to `tag-on-merge.yml` and `docs/versioning.md` too, delete what is in the `claude-only` ones, and install the current `next-version.sh`.

To add Claude to a repo that is set up for Copilot only, do the reverse for the wording: take Claude's steps from the template, and add the pointers, `CLAUDE.md` and `.claude/settings.json`.

## Check

- The check for leftover placeholders in `SKILL.md` covers `.github/` too. Leave out the files that don't exist.
- Every `applyTo` is one string without braces, and it matches the same files as `paths` in the template.
- `.github/copilot/settings.json` is valid JSON and has `"includeCoAuthoredBy": false`.
- Nothing mentions `.claude/workflow` any more, and both files are in `.github/dev-workflow/`.
- With both: every pointer leads to an existing file, and no rule text is left in `.claude/rules/`.
- With version tags, `bash .github/scripts/next-version.sh v1.4.2 copilot/x not-breaking feature` prints `v1.5.0`.
