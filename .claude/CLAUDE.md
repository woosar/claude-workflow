# claude-workflow

A Claude Code plugin, `dev-workflow`, that installs a Git and GitHub workflow and code rules in other repos. The product is the text in `skills/`, where `setup` holds the templates, `update` builds on it and `issues` plans a whole backlog, and the hook in `hooks/` that offers the first two.

## Rules

- This repo follows its own workflow: `skills/setup/templates/git-workflow.md`, with `master` as the base branch and worktrees in `../claude-workflow.wt/`. Read it before you start on anything. The files it names in `.claude/workflow/` are next to it here: `starting-work.md` and `finishing-work.md`.
- `git-workflow.md` loads in every session and every agent of the repos that use it, so it holds only what always applies. Details go in the other two. A test limits its size.
- Every merged pull request gets a new version, at least a PATCH, and reaches users right away. `.github/workflows/tag-on-merge.yml` does that. Never tag, publish a release or change `version` in `plugin.json` yourself. `docs/versioning.md` says what counts as breaking.
- The templates are general. They never mention a project they came from, or anything only one project needs. The code rules are the exception: each set is for one language or framework, and setup offers it only where it fits.
- Every placeholder and optional block in a template is listed in `skills/setup/SKILL.md`, and the other way round.
- `.github/workflows/tag-on-merge.yml`, `.github/scripts/next-version.sh`, `docs/versioning.md` and the issue and PR templates are this repo's filled-in copies. When you change a template, change its copy too.
- Link files relative to the skill's own `SKILL.md`. The skills are also installed without the plugin around them.
- The hook makes no network calls, prints nothing when there is nothing to offer, and never fails.
- Run `bash tests/run.sh` and `claude plugin validate --strict .` before opening a PR.
