# dev-workflow

A Git and GitHub workflow for [Claude Code](https://code.claude.com), installed in your repo by one command.

- **Issues** are the backlog. Problems found along the way become issues too.
- **One branch per issue**, each in its own worktree with its own agent.
- **Pull requests only.** Claude never pushes to your main branch and never merges.
- **Plan reviews:** every PR that carries out a plan says what went differently and why.
- **Version tags:** each merge gets the next `vX.Y.Z` and a GitHub Release.

Worktrees and version tags are optional.

## Install

You need a repo on GitHub and the [GitHub CLI](https://cli.github.com), logged in.

**Claude Code plugin:**

```sh
claude plugin marketplace add woosar/claude-workflow
claude plugin install dev-workflow@woosar
```

To update: `claude plugin marketplace update woosar`, then `claude plugin update dev-workflow@woosar`. You can also turn on auto-update for the marketplace in `/plugin`.

**Or copy the skill** with [skills.sh](https://skills.sh), if you want to edit it yourself:

```sh
npx skills@latest add woosar/claude-workflow
```

Pick one of the two, or you get the skill twice.

## Use

In the repo you want to set up, start Claude Code and run `/dev-workflow:setup-git-workflow` (`/setup-git-workflow` if you copied the skill).

It looks at the repo, asks about conflicts with your current rules, shows you a plan, and opens a pull request with the adapted files. Run it again later to pull in improvements.

## What you get

| File | Purpose |
|---|---|
| `.claude/rules/git-workflow.md` | the rules, loaded in every session |
| `.github/ISSUE_TEMPLATE/`, `.github/pull_request_template.md` | templates |
| `.github/workflows/tag-on-merge.yml`, `.github/scripts/`, `docs/versioning.md` | version tags (optional) |
| `docs/setup-gh.md` | how to install the GitHub CLI (optional) |

It also adds a few labels and sets the repo to squash merges.
