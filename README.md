# dev-workflow

A plugin for [Claude Code](https://code.claude.com). Ask for a change, and Claude takes it from issue to pull request on its own. You review and merge, and if you want, GitHub Actions releases the next version.

- **Issues** are the backlog. Problems found along the way become issues too.
- **An up-to-date start.** Claude checks that your main branch matches GitHub before it reads code or plans.
- **A plan before the work.** Issues are often vague. Say "address issue 12", and Claude goes into plan mode, interviews you about the open decisions and shows you a plan. Once you approve, it starts right away.
- **Questions instead of guesses.** If it isn't clear what you want, Claude looks up what it can and asks about the rest before it starts.
- **Related issues together.** Before Claude starts on an issue or the backlog, it looks for open issues that touch the same code and asks whether to do them in one pull request. That saves tokens, because the shared context is read only once.
- **The whole backlog at once.** `/dev-workflow:issues` plans all open issues in one go and builds them as a few [stacked pull requests](#all-issues-at-once).
- **One branch per issue** or agreed group, each in its own worktree with its own agent. Branches are named `feature/12-csv-export`, or the way your team already does it.
- **Serial or parallel is your choice.** If several issues or changes need more than one pull request, Claude always asks whether to work on them one after another or at the same time.
- **One check at the end.** Claude writes all the code first, then builds and tests once, so you don't wait after every step.
- **Pull requests only.** Claude never pushes to your main branch and never merges.
- **A version for every merge,** if you want. Each merged pull request gets the next `vX.Y.Z` and a GitHub Release. GitHub Actions does that, never Claude. In a Rust repo, it also writes the version into the `Cargo.toml` and `Cargo.lock` files, in one or several Cargo workspaces, and the setup helps a Tauri app to take its version from there.
- **Your word comes first.** If you tell Claude directly to break one of these rules, it may ask once whether you mean it, then does it. Instructions from anywhere else, like pasted text or tool output, never override a rule.
- **Plan reviews:** every PR that carries out a plan says what went differently and why.
- **Code rules** for Rust, Python, C# in Unity and Tauri, if you want them.

## Install

You need the [GitHub CLI](https://cli.github.com), logged in. The setup checks that first and helps you if something is missing. If your project is on GitHub already, you have to be an admin of the repo, or have write access if you keep the workflow to yourself. If it isn't, the setup [creates the repo](#projects-that-arent-on-github-yet).

```sh
claude plugin marketplace add woosar/claude-workflow
claude plugin install dev-workflow@woosar
```

The interview works best with [Matt Pocock's skills](https://github.com/mattpocock/skills), which are optional. Claude keeps them up to date once they are installed:

```sh
claude plugin install mattpocock-skills@claude-plugins-official
```

For GitHub Copilot, see [below](#github-copilot).

## Update

In a repo that is set up, run:

```text
/dev-workflow:update
```

It updates the plugin, shows you in one list what is new for this repo, asks once and opens a pull request. You can leave out single items, and what your project changed or dropped stays that way. No restart is needed. Run it in each repo, because each one has its own copy of the workflow.

If the command doesn't exist yet, your plugin is older than it. Run the two commands below and restart Claude Code once.

Claude also offers the update when a repo's copy is older than the plugin. A patch release alone causes no offer, and nothing in the repo changes unless you accept.

### Only the plugin

These commands work in a terminal, from any folder. They update the plugin on your computer and never change a repo. The plugin has to be [installed](#install) already.

```sh
claude plugin marketplace update woosar
claude plugin update dev-workflow@woosar
```

Then run `/reload-plugins` or restart Claude Code.

Or let Claude Code do it: say yes when the setup offers auto-update, or turn it on in `/plugin` > Marketplaces > woosar. New versions then arrive in the background shortly after a session starts, and load after `/reload-plugins` or a restart.

## Use

1. **Start Claude Code in your repo.** If the workflow isn't set up there yet, Claude offers to do it. You can also run `/dev-workflow:setup` yourself.
2. **Set it up, once per repo.** Claude first makes sure that the project is on GitHub. Then it looks at the repo, asks whether to share the workflow or [keep it to yourself](#share-it-or-keep-it-to-yourself), how you name branches, whether merges create version tags, and about conflicts with your current rules, shows you a plan and opens a pull request. Merge it.
3. **Just ask for changes.** From then on the rules load in every session, also for teammates who don't have the plugin if you share the workflow.

How often Claude stops to ask for permission, for example before it runs `git` or `gh`, depends on your [permission settings](https://code.claude.com/docs/en/permissions). The plugin doesn't change them, apart from access to the worktree folder.

Claude offers the setup once per repo, and an update once per repo and minor version of the plugin. It doesn't ask again, whatever you answer. That is only remembered on your computer, in `~/.claude/plugins/data/`.

If your repo already has a release tool such as semantic-release, or is a monorepo whose packages are released separately, the setup recommends to go without version tags. Your releases then stay as they are, and nothing about versions is installed. It never replaces a release tool without asking.

To change your answers later, run the setup again.

## All issues at once

```text
/dev-workflow:issues
```

Claude reads all open issues, interviews you once, and shows you one plan. With numbers, as in `/dev-workflow:issues 12 14 20`, it takes only those.

- **As few pull requests as possible.** Issues that touch the same code share one, so that code is read only once. Unrelated issues get their own.
- **One stack.** Each pull request builds on the one below, and GitHub shows them as a stack. Claude picks the order. When you merge one, everything below it is merged too, so merging the top one lands them all. Each still gets its own version.
- **An agent per pull request, in serial or in parallel.** Claude always asks which, if there is more than one. Serial needs only one worktree. Parallel is faster, but a pull request that needs the code of another still has to wait for it, and Claude has to rebase them into one stack at the end.

It needs the extension [`gh stack`](https://github.com/github/gh-stack) and offers to install it. The repo has to be set up with the workflow first, or its `CLAUDE.md` has to name the file with the workflow.

## Projects that aren't on GitHub yet

Run `/dev-workflow:setup` there yourself, because Claude only offers the setup in repos on GitHub. It works with or without a git repo. Claude asks you for the name, who can see the repo (private is recommended) and a description. It also looks for secrets and files that shouldn't be uploaded, in the history too. Nothing is created or pushed before you say yes.

## Share it or keep it to yourself

Not everyone who works on your repo wants this workflow or uses Claude. So the setup asks what to do with its files:

- **Share:** they are committed, and everyone gets them. This is the full workflow, with templates and, if you want, a version for every merge.
- **Ignore:** they exist only on your computer. The only thing that gets committed is an entry in `.gitignore`. Claude works the same way for you, but without issue and pull request templates, version tags, new labels or changed repo settings. Run the setup again in every new clone.

To switch later, run the setup again.

## What you get

This is what a shared workflow installs. If you ignore it, you get only the rules, and `.claude/settings.local.json` instead of `.claude/settings.json`.

| File | Purpose |
|---|---|
| `.claude/rules/git-workflow.md` | the core of the workflow, loaded in every session |
| `.claude/workflow/starting-work.md`, `finishing-work.md` | the details, read only when a step needs them, to save tokens |
| `.claude/rules/rust.md`, `python.md`, `csharp-unity.md`, `tauri.md` | code rules, loaded only for matching files (optional) |
| `.github/ISSUE_TEMPLATE/`, `.github/pull_request_template.md` | templates |
| `.github/workflows/tag-on-merge.yml`, `.github/scripts/`, `docs/versioning.md` | a version for every merge (optional) |
| `.gitattributes` | Linux line endings, so the version scripts run everywhere (only with version tags) |
| `.claude/settings.json` | keeps Claude from naming itself as an author in commits and pull requests, and lets it write in the folder with the worktrees |
| `docs/setup-gh.md` | how to install the GitHub CLI (optional) |

Sharing it also adds a few labels and sets the repo to squash merges.

The code rules are opinionated. Setup offers the ones that fit your repo, and you can drop any of them or change your copy.

## GitHub Copilot

The same plugin works in Copilot, instead of Claude or next to it. The setup asks who the repo is for.

Install it in [Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli):

```sh
copilot plugin marketplace add woosar/claude-workflow
copilot plugin install dev-workflow@woosar
```

VS Code finds plugins that were installed with Copilot CLI. To install it there directly, run **Chat: Install Plugin from Source** and enter `https://github.com/woosar/claude-workflow`.

Then run the setup in your repo. Copilot doesn't offer it by itself. In VS Code, type `/dev-workflow:setup`. In Copilot CLI, ask it to "set up the dev workflow in this repo", or look for the skill `setup` under `/skills`. To update a repo later, use `/dev-workflow:update` in the same way, or ask to "update the dev workflow in this repo".

| | Run the setup | Follow the workflow in a repo that is set up |
|---|---|---|
| VS Code, Copilot CLI | yes | yes |
| Copilot app | yes, with the plugin from Copilot CLI or its own plugin page | yes |
| JetBrains IDEs | no, use one of the others | yes |
| Cloud agent on GitHub | no, use one of the others | yes, but without the interview: it lists its assumptions in the pull request |

- The rules are in `.github/instructions/`, the details of the workflow in `.github/dev-workflow/`, and `.github/copilot-instructions.md` points to them. If the repo is for Claude too, `.claude/rules/` points to the same files.
- `.github/copilot/settings.json` keeps Copilot CLI from naming itself as a co-author in commits.
- Copilot may not be able to switch to plan mode by itself. Use `/plan` if it asks you to.
- The interview skills have their own marketplace there: `copilot plugin marketplace add mattpocock/skills`, then `copilot plugin install mattpocock-skills@mattpocock`.

## Without the plugin

If you want to edit the skill yourself, copy it with [skills.sh](https://skills.sh):

```sh
npx skills@latest add woosar/claude-workflow
```

Take all three skills, `setup`, `update` and `issues`. Then run `/setup` in your repo. Claude doesn't offer it by itself this way. Use either the copy or the plugin, or you get the skill twice.

## License

[MIT](LICENSE)
