# claude-workflow

A Claude Code plugin with one skill, `setup-git-workflow`, that installs a Git and GitHub workflow in other repos. The product is the text in `skills/setup-git-workflow/`.

## Rules

- This repo follows its own workflow: `skills/setup-git-workflow/templates/git-workflow.md`, with `master` as the base branch, worktrees in `../claude-workflow.wt/`, and without version tags. Read it before you commit anything.
- The templates are general. They never mention a project they came from, or anything only one project needs.
- Every placeholder and optional block in a template is listed in `SKILL.md`, and the other way round.
- Link files relative to `SKILL.md`. The skill is also installed without the plugin around it.
- Run `bash tests/run.sh` and `claude plugin validate --strict .` before opening a PR.
